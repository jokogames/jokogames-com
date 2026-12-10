require "test_helper"

class AddonsControllerTest < ActionDispatch::IntegrationTest
  test "an addon's page links to CurseForge and lists its release" do
    get addon_path("mythic-essentials")
    assert_response :success
    assert_select "h1", "Mythic Essentials"
    assert_select "a[href='https://www.curseforge.com/wow/addons/mythic-essentials']"
    assert_select "[data-joko-downloads][data-repo='mythic-essentials']"
  end

  test "the page follows the language" do
    cookies[:locale] = "fr"
    get addon_path("world-quest-essentials")
    assert_select "a", "Ouvrir sur CurseForge"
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
