require "test_helper"

class PasswordsControllerTest < ActionDispatch::IntegrationTest
  setup { @user = users(:one) }

  test "new" do
    get new_password_path
    assert_response :success
  end

  test "create sends a reset link" do
    post passwords_path, params: { email_address: " ONE@example.com " }
    assert_enqueued_email_with PasswordsMailer, :reset, args: [ @user ]
    assert_redirected_to new_session_path
    follow_redirect!
    assert_select ".flash", /reset link is on its way/
  end

  test "create for an unknown address says the same and sends nothing" do
    post passwords_path, params: { email_address: "missing-user@example.com" }
    assert_enqueued_emails 0
    assert_redirected_to new_session_path
  end

  test "edit with an invalid token" do
    get edit_password_path("invalid token")
    assert_redirected_to new_password_path
  end

  test "update changes the password and signs out every device" do
    @user.sessions.create!
    assert_changes -> { @user.reload.password_digest } do
      put password_path(@user.password_reset_token), params: { password: "a new long secret", password_confirmation: "a new long secret" }
    end
    assert_redirected_to new_session_path
    assert_empty @user.sessions
  end

  test "update refuses a short or mismatched password" do
    assert_no_changes -> { @user.reload.password_digest } do
      put password_path(@user.password_reset_token), params: { password: "short", password_confirmation: "short" }
    end
    assert_response :unprocessable_content
    assert_select ".errors li"
  end
end
