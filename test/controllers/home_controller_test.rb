require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  test "lists every project in English by default" do
    get root_path
    assert_response :success
    assert_select "html[lang=en]"
    assert_select "h2", "Projects"
    assert_select "a.card", Catalog.projects.size
  end

  test "has a site header with the logo and a tab per section, and a footer" do
    get root_path
    assert_select "header.site-header a.logo[href='/']"
    assert_select "nav.tabs a", 3
    assert_select "nav.tabs a.current[aria-current=page]", "Home"
    %w[projects about].each do |id|
      assert_select "nav.tabs a[href='/##{id}']"
      assert_select "section##{id}"
    end
    assert_select "footer.site-footer a[href='https://github.com/jokogames']"
  end

  test "shows neither the addons nor the projects left out" do
    get root_path
    assert_select "a[href*=addons]", 0
    %w[factory noplay rts sensors].each { |repo| assert_select "a.card[href='/#{repo}/']", 0 }
  end

  test "speaks English only, whatever the browser or an old choice asks for" do
    cookies[:locale] = "fr"
    get root_path, headers: { "Accept-Language" => "fr-FR,fr;q=0.9,en;q=0.8" }
    assert_select "html[lang=en]"
    assert_select "h2", "Projects"
    assert_select ".lang", 0
  end

  test "the old switch to French leads to the English page" do
    patch locale_path(:fr)
    assert_redirected_to root_path
    assert_nil cookies[:locale]
  end

  test "rejects unknown languages" do
    patch "/locale/de"
    assert_response :not_found
  end
end
