class AccountMailer < ApplicationMailer
  def confirmation(user)
    @user = user
    @token = user.generate_token_for(:email_confirmation)
    in_locale_of(user) { mail subject: t(".subject"), to: user.email_address }
  end
end
