class ApplicationMailer < ActionMailer::Base
  default from: email_address_with_name("noreply@jokogames.com", "Joko Games")
  layout "mailer"

  private
    # Mails go out in the language the player chose if the site offers it, whatever the language of
    # the request.
    def in_locale_of(user, &)
      locale = I18n.locale_available?(user.locale) ? user.locale : I18n.default_locale
      I18n.with_locale(locale, &)
    end
end
