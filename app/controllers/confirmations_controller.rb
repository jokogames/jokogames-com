# The e-mail confirmation link, and sending it again from the account page.
class ConfirmationsController < ApplicationController
  allow_unauthenticated_access only: :show
  rate_limit to: 3, within: 10.minutes, only: :create, with: -> { redirect_to account_path, alert: t("rate_limited") }

  def show
    if (user = User.find_by_token_for(:email_confirmation, params[:token]))
      user.confirm!
      redirect_to(authenticated? ? account_path : new_session_path, notice: t(".confirmed"))
    else
      redirect_to root_path, alert: t(".invalid")
    end
  end

  def create
    AccountMailer.confirmation(current_user).deliver_later unless current_user.confirmed?
    redirect_to account_path, notice: t(".sent", email: current_user.email_address)
  end
end
