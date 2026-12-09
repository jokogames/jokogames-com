require "test_helper"

# How a game signs a player in, end to end: authorization code + PKCE (native and web games), the
# device flow (no browser on the device), refreshing, and checking tokens with the published keys.
class OauthFlowTest < ActionDispatch::IntegrationTest
  REDIRECT = "http://127.0.0.1:53682/callback".freeze

  setup do
    @client = Doorkeeper::Application.create!(name: "Red Skirmish", uid: "red-skirmish",
      redirect_uri: "http://127.0.0.1/callback\nhttps://jokogames.com/project-rts/play/",
      scopes: "openid profile email", confidential: false)
    @user = users(:one)
    @verifier = SecureRandom.urlsafe_base64(48)
    @challenge = Base64.urlsafe_encode64(Digest::SHA256.digest(@verifier), padding: false)
  end

  test "discovery describes the provider" do
    get "/.well-known/openid-configuration"
    config = response.parsed_body
    assert_equal Oidc.issuer, config["issuer"]
    assert_includes config["grant_types_supported"], "device_code"
    assert_includes config["code_challenge_methods_supported"], "S256"
  end

  test "a signed-out player is sent to the sign-in page, then back" do
    get "/oauth/authorize", params: authorize_params
    assert_redirected_to new_session_path

    post session_path, params: { email_address: @user.email_address, password: "correct horse" }
    assert_match %r{/oauth/authorize\?}, response.location
  end

  test "an unconfirmed player cannot sign in to a game" do
    sign_in_as users(:two)
    get "/oauth/authorize", params: authorize_params
    assert_redirected_to account_path
  end

  test "PKCE is required" do
    sign_in_as @user
    get "/oauth/authorize", params: authorize_params.except(:code_challenge, :code_challenge_method)
    assert_response :bad_request
  end

  test "a native game gets signed tokens for any loopback port" do
    sign_in_as @user
    get "/oauth/authorize", params: authorize_params
    assert_response :redirect
    callback = URI(response.location)
    assert_equal "127.0.0.1", callback.host
    assert_equal 53682, callback.port
    code = Rack::Utils.parse_query(callback.query).fetch("code")

    post "/oauth/token", params: { grant_type: "authorization_code", code: code, client_id: "red-skirmish",
      redirect_uri: REDIRECT, code_verifier: @verifier }
    assert_response :success
    tokens = response.parsed_body

    access = verify(tokens["access_token"])
    assert_equal @user.id.to_s, access["sub"]
    assert_equal "red-skirmish", access["aud"]
    assert_equal "PlayerOne", access["preferred_username"]
    assert_equal Oidc.issuer, access["iss"]

    id_token = verify(tokens["id_token"])
    assert_equal "PlayerOne", id_token["preferred_username"]
    assert_equal "en", id_token["locale"]

    post "/oauth/token", params: { grant_type: "refresh_token", refresh_token: tokens["refresh_token"], client_id: "red-skirmish" }
    assert_response :success
    assert_equal @user.id.to_s, verify(response.parsed_body["access_token"])["sub"]
  end

  test "a wrong verifier is refused" do
    sign_in_as @user
    get "/oauth/authorize", params: authorize_params
    code = Rack::Utils.parse_query(URI(response.location).query).fetch("code")
    post "/oauth/token", params: { grant_type: "authorization_code", code: code, client_id: "red-skirmish",
      redirect_uri: REDIRECT, code_verifier: "not-the-verifier" * 3 }
    assert_response :bad_request
  end

  test "an unknown redirect is refused" do
    sign_in_as @user
    get "/oauth/authorize", params: authorize_params.merge(redirect_uri: "https://evil.example/callback")
    assert_response :bad_request
  end

  test "a device without a browser signs in with a typed code" do
    post "/oauth/authorize_device", params: { client_id: "red-skirmish", scope: "openid profile" }
    assert_response :success
    device = response.parsed_body
    assert_match %r{/activate\z}, device["verification_uri"]

    post "/oauth/token", params: { grant_type: "urn:ietf:params:oauth:grant-type:device_code",
      device_code: device["device_code"], client_id: "red-skirmish" }
    assert_equal "authorization_pending", response.parsed_body["error"]

    sign_in_as @user
    typed = device["user_code"].downcase.scan(/..../).join("-")
    post "/oauth/device", params: { user_code: typed }
    assert_redirected_to "http://www.example.com/oauth/device"

    travel 6.seconds do
      post "/oauth/token", params: { grant_type: "urn:ietf:params:oauth:grant-type:device_code",
        device_code: device["device_code"], client_id: "red-skirmish" }
    end
    assert_response :success
    assert_equal "PlayerOne", verify(response.parsed_body["access_token"])["preferred_username"]
  end

  test "the code page speaks the player's language" do
    sign_in_as users(:one).tap { |u| u.update!(locale: "fr") }
    get "/activate?user_code=ABCD"
    follow_redirect!
    assert_select "h1", "Connecter un appareil"
    assert_select "input[name=user_code][value=ABCD]"
  end

  test "deleting the account deletes its tokens" do
    Doorkeeper::AccessToken.create!(application: @client, resource_owner_id: @user.id, scopes: "openid")
    assert_difference -> { Doorkeeper::AccessToken.count }, -1 do
      @user.destroy!
    end
  end

  private
    def authorize_params
      { client_id: "red-skirmish", redirect_uri: REDIRECT, response_type: "code", scope: "openid profile",
        code_challenge: @challenge, code_challenge_method: "S256", state: "xyz", nonce: "n-1" }
    end

    # What a game server does: check the signature with the published key set, then the claims.
    def verify(token)
      get "/oauth/discovery/keys"
      jwks = JWT::JWK::Set.new(response.parsed_body)
      JWT.decode(token, nil, true, algorithms: [ "RS256" ], jwks: jwks, iss: Oidc.issuer, verify_iss: true).first
    end
end
