class ApplicationController < ActionController::Base
  include Localized

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes the importmap shown to browsers when it changes, so they fetch it again.
  stale_when_importmap_changes
end
