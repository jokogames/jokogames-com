# Signing out one of the player's other devices from the account page.
class Account::SessionsController < ApplicationController
  def destroy
    current_user.sessions.find(params[:id]).destroy
    redirect_to account_path, notice: t(".revoked")
  end
end
