# The page where a player types the code shown by a game running without a browser.
class DeviceAuthorizationsController < Doorkeeper::DeviceAuthorizationGrant::DeviceAuthorizationsController
  layout "application"

  private
    def user_code = DeviceUserCode.normalize(params[:user_code])
end
