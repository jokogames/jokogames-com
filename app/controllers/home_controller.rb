class HomeController < ApplicationController
  allow_unauthenticated_access

  def show
    @sections = Catalog.sections
  end
end
