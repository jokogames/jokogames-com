class HomeController < ApplicationController
  def show
    @sections = Catalog.sections
  end
end
