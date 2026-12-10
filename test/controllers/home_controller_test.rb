require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  test "lists every project in English by default" do
    get root_path
    assert_response :success
    assert_select "html[lang=en]"
    assert_select "h2", "Games"
    assert_select "a.card", Catalog.sections.sum { |s| s.projects.size }
  end

  test "has a site header with the logo and a tab per section, and a footer" do
    get root_path
    assert_select "header.site-header a.logo[href='/']"
    assert_select "nav.tabs a", 5
    assert_select "nav.tabs a.current[aria-current=page]", "Home"
    %w[games tools addons about].each do |id|
      assert_select "nav.tabs a[href='/##{id}']"
      assert_select "section##{id}"
    end
    assert_select "footer.site-footer a[href='https://github.com/jokogames']"
  end

  test "lights the Addons tab on an addon's page" do
    get addon_path(Catalog.addon("mythic-essentials").repo)
    assert_select "nav.tabs a.current", "Addons"
  end

  test "follows the browser language" do
    get root_path, headers: { "Accept-Language" => "fr-FR,fr;q=0.9,en;q=0.8" }
    assert_select "html[lang=fr]"
    assert_select "h2", "Jeux"
  end

  test "prefers the weightiest supported language" do
    get root_path, headers: { "Accept-Language" => "de;q=1.0,en;q=0.5,fr;q=0.8" }
    assert_select "html[lang=fr]"
  end

  test "the language switch wins over the browser" do
    patch locale_path(:en), headers: { "Accept-Language" => "fr" }
    assert_redirected_to root_path
    get root_path, headers: { "Accept-Language" => "fr" }
    assert_select "html[lang=en]"
  end

  test "rejects unknown languages" do
    patch "/locale/de"
    assert_response :not_found
  end
end
