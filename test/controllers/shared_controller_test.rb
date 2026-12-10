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
end
