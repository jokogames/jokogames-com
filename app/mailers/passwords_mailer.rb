class PasswordsMailer < ApplicationMailer
  def reset(user)
    @user = user
    in_locale_of(user) { mail subject: t(".subject"), to: user.email_address }
  end
end
