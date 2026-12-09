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
end
