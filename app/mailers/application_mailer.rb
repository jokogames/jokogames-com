class ApplicationMailer < ActionMailer::Base
  default from: email_address_with_name("noreply@jokogames.com", "Joko Games")
  layout "mailer"

  private
    # Mails go out in the language the player chose, whatever the language of the request.
    def in_locale_of(user, &)
      I18n.with_locale(user.locale, &)
    end
end
