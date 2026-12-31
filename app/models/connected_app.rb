# A game or tool a player has signed in to with their account, from the sign-ins the site gave out.
class ConnectedApp < Data.define(:name, :href, :logo, :first_at, :last_at)
  def self.of(user)
    tokens = Doorkeeper::AccessToken.where(resource_owner_id: user.id).group(:application_id)
    first, last = tokens.minimum(:created_at), tokens.maximum(:created_at)

    # A client that is not among the home page's projects is a retired one, without a page: left out.
    Doorkeeper::Application.where(id: last.keys).filter_map do |app|
      project = Catalog.projects.find { |p| p.repo == app.uid } or next
      new(name: project.name, href: project.href, logo: project.logo, first_at: first[app.id], last_at: last[app.id])
    end.sort_by(&:last_at).reverse
  end
end
