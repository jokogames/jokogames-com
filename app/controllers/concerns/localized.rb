# Picks the language of each request: the signed-in player's saved language, then the visitor's
# choice (cookie set by the FR/EN switch), then the browser's Accept-Language header, then English.
module Localized
  extend ActiveSupport::Concern

  COOKIE = :locale

  included do
    around_action :switch_locale
  end

  private
    def switch_locale(&action)
      I18n.with_locale(detected_locale, &action)
    end

    def detected_locale
      supported(authenticated_user&.locale) || supported(cookies[COOKIE]) || browser_locale || I18n.default_locale
    end

    def authenticated_user
      resume_session&.user
    end

    # Accept-Language lists languages with optional weights: "fr-FR,fr;q=0.9,en;q=0.8".
    def browser_locale
      header = request.headers["Accept-Language"].to_s
      header.split(",")
        .map { |part| part.strip.split(";q=") }
        .sort_by { |(_, weight)| -(weight || "1").to_f }
        .lazy
        .filter_map { |(tag, _)| supported(tag.to_s.split("-").first) }
        .first
    end

    def supported(code)
      code = code.to_s.downcase
      I18n.available_locales.map(&:to_s).include?(code) ? code.to_sym : nil
    end
end
