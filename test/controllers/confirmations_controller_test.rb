require "test_helper"

class ConfirmationsControllerTest < ActionDispatch::IntegrationTest
  setup { @user = users(:two) }

  test "the link confirms the address once" do
    token = @user.generate_token_for(:email_confirmation)
    get confirmation_path(token)
    assert_redirected_to new_session_path
    assert @user.reload.confirmed?

    get confirmation_path(token)
    assert_redirected_to root_path
  end

  test "a bad link is refused" do
    get confirmation_path("nope")
    assert_redirected_to root_path
    assert_not @user.reload.confirmed?
  end

  test "the link is sent again on request" do
    sign_in_as @user
    post confirmations_path
    assert_enqueued_email_with AccountMailer, :confirmation, args: [ @user ]
  end
end
