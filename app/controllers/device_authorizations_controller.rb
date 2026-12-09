# The page where a player types the code shown by a game running without a browser.
class DeviceAuthorizationsController < Doorkeeper::DeviceAuthorizationGrant::DeviceAuthorizationsController
  private
    def user_code = DeviceUserCode.normalize(params[:user_code])
end
