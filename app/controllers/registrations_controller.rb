# Creating an account: the player is signed in at once and receives a link to confirm the address.
class RegistrationsController < ApplicationController
  allow_unauthenticated_access
  rate_limit to: 5, within: 10.minutes, only: :create, with: -> { redirect_to new_registration_path, alert: t("rate_limited") }

  def new
    redirect_to account_path if authenticated?
    @user = User.new
  end

  def create
    @user = User.new(registration_params.merge(locale: I18n.locale))
    if @user.save
      start_new_session_for @user
      AccountMailer.confirmation(@user).deliver_later
      redirect_to account_path, notice: t(".created", email: @user.email_address)
    else
      render :new, status: :unprocessable_content
    end
  end

  private
    def registration_params
      params.expect(user: %i[ username email_address password password_confirmation ])
    end
end
