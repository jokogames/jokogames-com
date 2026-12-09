require "test_helper"

class CatalogTest < ActiveSupport::TestCase
  test "every project has an English and a French description" do
    Catalog.sections.flat_map(&:projects).each do |project|
      I18n.available_locales.each do |locale|
        assert project.descriptions[locale.to_s].present?, "#{project.repo} lacks #{locale}"
      end
    end
  end

  test "descriptions follow the current locale" do
    rts = Catalog.sections.flat_map(&:projects).find { |p| p.repo == "project-rts" }
    I18n.with_locale(:fr) { assert_match "stratégie", rts.description }
    assert_equal "project-rts", rts.subtitle
  end
end
