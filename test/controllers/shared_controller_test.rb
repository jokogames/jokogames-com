require "test_helper"

class SharedControllerTest < ActionDispatch::IntegrationTest
  test "serves joko.js to the projects' pages, cached for an hour" do
    get "/shared/joko.js"
    assert_response :success
    assert_equal "text/javascript", response.media_type
    assert_match "data-joko-downloads", response.body
    assert_match "max-age=3600", response.headers["Cache-Control"]
  end

  test "nothing else under /shared" do
    get "/shared/other.js"
    assert_response :not_found
  end

  test "serves the shared look, the same file as the site's own" do
    get "/shared/joko.css"
    assert_response :success
    assert_equal "text/css", response.media_type
    assert_match ".site-header", response.body
    assert_match ".joko-page", response.body
  end

  test "says nobody is signed in to a visitor" do
    get "/shared/me.json"
    assert_response :success
    assert_equal({}, response.parsed_body)
    assert_match "no-store", response.headers["Cache-Control"]
  end

  test "says who is signed in" do
    user = users(:one)
    sign_in_as user
    get "/shared/me.json"
    assert_equal user.username, response.parsed_body["username"]
  end
end
