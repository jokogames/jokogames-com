# The FR/EN switch: remembers the choice for a year and goes back where the visitor was.
class LocalesController < ApplicationController
  def update
    locale = supported(params[:locale])
    cookies[Localized::COOKIE] = { value: locale, expires: 1.year, same_site: :lax } if locale
    redirect_back_or_to root_path
  end
end
