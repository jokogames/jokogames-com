# The FR/EN switch: remembers the choice for a year (and on the account when signed in), then goes
# back where the visitor was.
class LocalesController < ApplicationController
  allow_unauthenticated_access

  def update
    if (locale = supported(params[:locale]))
      cookies[Localized::COOKIE] = { value: locale, expires: 1.year, same_site: :lax }
      authenticated_user&.update(locale: locale)
    end
    redirect_back_or_to root_path
  end
end
