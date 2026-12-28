require "test_helper"

class RedirectsTest < ActionDispatch::IntegrationTest
  test "the addons' old pages lead to CurseForge" do
    %w[mythic-essentials trading-essentials world-quest-essentials].each do |repo|
      get "/addons/#{repo}"
      assert_redirected_to "https://www.curseforge.com/wow/addons/#{repo}"
      assert_response :moved_permanently
    end
  end

  test "an unknown addon is not found" do
    get "/addons/nothing-here"
    assert_response :not_found
  end

  test "the old PC Sensors address leads to the new one" do
    get "/project-sensors/"
    assert_redirected_to "/sensors/"
    assert_response :moved_permanently
  end
end
