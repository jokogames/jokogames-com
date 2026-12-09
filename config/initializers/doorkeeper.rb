# OAuth 2 / OpenID Connect provider for the games. Every client is a Joko Games game, so players are
# never asked to approve one: signing in is enough. Games are public clients (no secret) and must
# use PKCE. Access tokens are JWTs signed with the OIDC key, so game servers can check them offline.
Doorkeeper.configure do
  orm :active_record
  base_controller "ApplicationController"

  # The player signed in on the website. Games need a confirmed address.
  resource_owner_authenticator do
    web_session = Session.find_by(id: cookies.signed[:session_id]) if cookies.signed[:session_id]
    user = web_session&.user
    if user.nil?
      session[:return_to_after_authenticating] = request.url
      redirect_to main_app.new_session_url
      nil
    elsif !user.confirmed?
      redirect_to main_app.account_url, alert: I18n.t("oauth.unconfirmed")
      nil
    else
      user
    end
  end

  # No admin pages: clients are managed from config/oauth_clients.yml.
  admin_authenticator { head :forbidden }

  grant_flows %w[authorization_code device_code refresh_token]
  force_pkce
  skip_authorization { true }

  access_token_expires_in 1.hour
  authorization_code_expires_in 5.minutes
  use_refresh_token
  access_token_generator "::Doorkeeper::JWT"

  default_scopes :openid
  optional_scopes :profile, :email
  enforce_configured_scopes

  # Web games redirect over HTTPS; native games to http://127.0.0.1:<any port> (RFC 8252), and
  # local development to http://localhost.
  force_ssl_in_redirect_uri do |uri|
    !Doorkeeper::OAuth::Helpers::URIChecker.loopback_uri?(uri) && uri.host != "localhost"
  end
end

Doorkeeper::JWT.configure do
  signing_method :rs256
  secret_key Oidc.signing_pem
  token_headers { |_opts| { kid: Oidc.kid } }

  token_payload do |opts|
    user = User.find(opts[:resource_owner_id])
    now = Time.current.to_i
    {
      iss: Oidc.issuer,
      sub: user.id.to_s,
      aud: opts[:application].uid,
      client_id: opts[:application].uid,
      scope: opts[:scopes].to_s,
      preferred_username: user.username,
      locale: user.locale,
      iat: now,
      exp: now + opts[:expires_in].to_i,
      jti: SecureRandom.uuid
    }
  end
end
