class HomeController < ApplicationController
  allow_unauthenticated_access

  def show
    @projects = Catalog.projects
  end
end
