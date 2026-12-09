# The player's own account: name, language, address, password, signed-in devices, deletion.
# Changing the address or the password, or deleting the account, asks for the current password.
class AccountsController < ApplicationController
  def show
    @user = current_user
  end

  def update
    @user = current_user
    if sensitive_change? && !@user.authenticate(params.dig(:user, :current_password).to_s)
      @user.assign_attributes(account_params)
      @user.errors.add(:current_password, :invalid)
      return render :show, status: :unprocessable_content
    end

    email_changed = account_params[:email_address].present? && account_params[:email_address].strip.downcase != @user.email_address
    if @user.update(account_params)
      AccountMailer.confirmation(@user).deliver_later if email_changed
      @user.sessions.where.not(id: Current.session.id).destroy_all if account_params[:password].present?
      redirect_to account_path, notice: t(".updated")
    else
      render :show, status: :unprocessable_content
    end
  end

  def destroy
    if current_user.authenticate(params[:current_password].to_s)
      current_user.destroy!
      cookies.delete(:session_id)
      redirect_to root_path, status: :see_other, notice: t(".deleted")
    else
      redirect_to account_path, alert: t(".wrong_password")
    end
  end

  private
    def account_params
      @account_params ||= params.expect(user: %i[ username locale email_address password password_confirmation ])
        .reject { |key, value| %w[password password_confirmation].include?(key) && value.blank? }
    end

    def sensitive_change?
      account_params[:password].present? ||
        (account_params[:email_address].present? && account_params[:email_address].strip.downcase != @user.email_address)
    end
end
