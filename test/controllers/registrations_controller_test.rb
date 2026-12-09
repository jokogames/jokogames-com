require "test_helper"

class RegistrationsControllerTest < ActionDispatch::IntegrationTest
  test "new" do
    get new_registration_path
    assert_response :success
  end

  test "create signs the player in and sends a confirmation link" do
    assert_difference -> { User.count } do
      post registration_path, params: { user: { username: "Nova", email_address: "Nova@Example.com",
        password: "long enough secret", password_confirmation: "long enough secret" } },
        headers: { "Accept-Language" => "fr" }
    end
    user = User.find_by!(email_address: "nova@example.com")
    assert_equal "fr", user.locale
    assert_not user.confirmed?
    assert_enqueued_email_with AccountMailer, :confirmation, args: [ user ]
    assert_redirected_to account_path
    assert cookies[:session_id]
  end

  test "create refuses a taken name whatever the case" do
    assert_no_difference -> { User.count } do
      post registration_path, params: { user: { username: "playerone", email_address: "x@example.com",
        password: "long enough secret", password_confirmation: "long enough secret" } }
    end
    assert_response :unprocessable_content
    assert_select ".errors li", /Player name/
  end
end
