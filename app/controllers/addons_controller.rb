# An addon's presentation page, /addons/<repo>: its description from config/catalog.yml, its
# CurseForge page, and its GitHub release (read by /shared/joko.js in the visitor's browser).
class AddonsController < ApplicationController
  allow_unauthenticated_access

  def show
    @addon = Catalog.addon(params[:repo]) or raise ActionController::RoutingError, "no addon #{params[:repo]}"
  end
end
