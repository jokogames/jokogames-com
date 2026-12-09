require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  test "lists every project in English by default" do
    get root_path
    assert_response :success
    assert_select "html[lang=en]"
    assert_select "h2", "Games"
    assert_select "a.card", Catalog.sections.sum { |s| s.projects.size }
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
