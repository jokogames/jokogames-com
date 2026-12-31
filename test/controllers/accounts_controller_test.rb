require "test_helper"

class AccountsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    sign_in_as @user
  end

  test "show needs a signed-in player" do
    sign_out
    get account_path
    assert_redirected_to new_session_path
  end

  test "show" do
    get account_path
    assert_response :success
    assert_select "h1", /PlayerOne/
  end

  test "the page shows the player's Everfold figures" do
    with_everfold("PlayerOne" => { ore: 1200, photons: 100, merit: 3, quests: 2, ships: [ "Remorqueur" ], bases: 1 }) do
      patch account_path, params: { user: { everfold_name: " PlayerOne " } }
      assert_redirected_to account_path
      assert_equal "PlayerOne", @user.reload.everfold_name
      get account_path
      assert_select "#games dd", "1,200"
      assert_select "#games p", /Remorqueur/

      patch account_path, params: { user: { everfold_name: "Nobody" } }
      get account_path
      assert_select "#games dl", false
      assert_select "#games p", /Nobody plays as Nobody/

      patch account_path, params: { user: { everfold_name: "" } }
      assert_nil @user.reload.everfold_name
    end
  end

  test "a name Everfold would refuse is refused" do
    patch account_path, params: { user: { everfold_name: "no spaces" } }
    assert_response :unprocessable_content
    assert_nil @user.reload.everfold_name
  end

  test "the page works without the summary of Everfold" do
    @user.update!(everfold_name: "PlayerOne")
    get account_path
    assert_response :success
  end

  test "the page shows the apps signed in to, the player's own only" do
    app = Doorkeeper::Application.create!(uid: "time", name: "Time", redirect_uri: "http://127.0.0.1/callback",
                                          scopes: "openid", confidential: false)
    token = { application: app, scopes: "openid", expires_in: 3600 }
    Doorkeeper::AccessToken.create!(**token, resource_owner_id: users(:two).id)
    get account_path
    assert_select "#games a[href='/time']", count: 0

    Doorkeeper::AccessToken.create!(**token, resource_owner_id: @user.id)
    get account_path
    assert_select "#games a[href='/time']", "Time Utilities"
  end

  test "a retired app is left out" do
    app = Doorkeeper::Application.create!(uid: "red-skirmish", name: "Red Skirmish", redirect_uri: "http://127.0.0.1/callback",
                                          scopes: "openid", confidential: false)
    Doorkeeper::AccessToken.create!(application: app, scopes: "openid", expires_in: 3600, resource_owner_id: @user.id)
    get account_path
    assert_response :success
    assert_select "#games h3", text: "Red Skirmish", count: 0
  end

  test "renaming needs no password" do
    patch account_path, params: { user: { username: "PlayerUno", locale: "fr" } }
    assert_redirected_to account_path
    assert_equal "PlayerUno", @user.reload.username
    assert_equal "fr", @user.locale
  end

  test "a new address needs the current password and a new confirmation" do
    patch account_path, params: { user: { email_address: "new@example.com" } }
    assert_response :unprocessable_content
    assert_equal "one@example.com", @user.reload.email_address

    patch account_path, params: { user: { email_address: "new@example.com", current_password: "correct horse" } }
    assert_redirected_to account_path
    assert_equal "new@example.com", @user.reload.email_address
    assert_not @user.confirmed?
    assert_enqueued_email_with AccountMailer, :confirmation, args: [ @user ]
  end

  test "a new password signs out the other devices" do
    other = @user.sessions.create!
    patch account_path, params: { user: { password: "brand new secret", password_confirmation: "brand new secret", current_password: "correct horse" } }
    assert_redirected_to account_path
    assert_not Session.exists?(other.id)
    assert @user.reload.authenticate("brand new secret")
  end

  test "another device can be signed out" do
    other = @user.sessions.create!
    delete account_session_path(other)
    assert_not Session.exists?(other.id)
  end

  test "another player's device cannot be signed out" do
    theirs = users(:two).sessions.create!
    delete account_session_path(theirs)
    assert_response :not_found
    assert Session.exists?(theirs.id)
  end

  test "deletion needs the password" do
    delete account_path, params: { current_password: "wrong" }
    assert User.exists?(@user.id)

    delete account_path, params: { current_password: "correct horse" }
    assert_redirected_to root_path
    assert_not User.exists?(@user.id)
  end

  private
    # The real script makes the summary, from a small save.
    def with_everfold(players)
      Dir.mktmpdir do |dir|
        save, summary = File.join(dir, "galaxy.json"), File.join(dir, "players.json")
        ships = players.flat_map do |name, player|
          player[:ships].map { |ship| { name: ship, owner: name, base: false } } +
            Array.new(player[:bases]) { { name: "Base", owner: name, base: true } }
        end
        File.write(save, {
          players: players.transform_values { |p| p.slice(:ore, :photons, :merit).merge(quests_done: Array.new(p[:quests], "quest"), bot: false) },
          ships: ships.each_with_index.to_h { |ship, i| [ i, ship ] }
        }.to_json)
        assert system(RbConfig.ruby, Rails.root.join("deploy/everfold-players.rb").to_s, save, summary)
        ENV["EVERFOLD_PLAYERS_PATH"] = summary
        yield
      ensure
        ENV.delete("EVERFOLD_PLAYERS_PATH")
      end
    end
end
