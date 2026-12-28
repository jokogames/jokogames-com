require "test_helper"

class SessionsControllerTest < ActionDispatch::IntegrationTest
  setup { @user = users(:one) }

  test "new" do
    get new_session_path
    assert_response :success
  end

  test "create with valid credentials" do
    post session_path, params: { email_address: @user.email_address, password: "correct horse" }
    assert_redirected_to root_path
    assert cookies[:session_id]
  end

  test "create with invalid credentials" do
    post session_path, params: { email_address: @user.email_address, password: "wrong" }
    assert_redirected_to new_session_path(email_address: @user.email_address)
    assert_nil cookies[:session_id]
  end

  test "destroy" do
    sign_in_as @user
    delete session_path
    assert_redirected_to root_path
    assert_empty cookies[:session_id]
  end

  test "a player who had chosen French sees the site in English" do
    sign_in_as users(:two)
    get root_path, headers: { "Accept-Language" => "en" }
    assert_select "html[lang=en]"
  end
end
