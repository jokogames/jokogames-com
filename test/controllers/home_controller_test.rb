require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  test "lists every project in English by default" do
    get root_path
    assert_response :success
    assert_select "html[lang=en]"
    assert_select "h1", "Projects"
    assert_select "a.band[style*='--tint: #']", Catalog.projects.size
  end

  test "has a header with the logo and the ways in, without tabs, and a footer" do
    get root_path
    assert_select "header.site-header a.logo[href='/']"
    assert_select "header.site-header nav", 0
    assert_select "header.site-header a.login[href='/login']", "Sign in"
    assert_select "header.site-header a.register[href='/signup']", "Register"
    assert_select "section#projects"
    assert_select "#about, a[href*='#about']", 0
    assert_select "footer.site-footer a[href='https://github.com/jokogames']"
    assert_select "footer.site-footer form[action='/login']", 0
  end

  test "a signed-in player finds the account in the header, and signing out far from it, in the footer" do
    sign_in_as users(:one)
    get root_path
    assert_select "header.site-header a.account[href='/account'] .who", users(:one).username
    assert_select "header.site-header form", 0
    assert_select "footer.site-footer form[action='/login'] input[name=_method][value=delete]"
  end

  test "shows neither the addons nor the projects left out" do
    get root_path
    assert_select "a[href*=addons]", 0
    %w[factory noplay rts sensors].each { |repo| assert_select "a.band[href='/#{repo}/']", 0 }
  end

  test "speaks English only, whatever the browser or an old choice asks for" do
    cookies[:locale] = "fr"
    get root_path, headers: { "Accept-Language" => "fr-FR,fr;q=0.9,en;q=0.8" }
    assert_select "html[lang=en]"
    assert_select "h1", "Projects"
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
