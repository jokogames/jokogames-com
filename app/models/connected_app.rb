# A game or tool a player has signed in to with their account, from the sign-ins the site gave out.
class ConnectedApp < Data.define(:name, :href, :logo, :first_at, :last_at)
  # Clients whose page is not among the home page's projects.
  ELSEWHERE = { "red-skirmish" => { href: "/rts/", logo: "/logos/rts.svg" } }.freeze

  def self.of(user)
    tokens = Doorkeeper::AccessToken.where(resource_owner_id: user.id).group(:application_id)
    first, last = tokens.minimum(:created_at), tokens.maximum(:created_at)

    Doorkeeper::Application.where(id: last.keys).map do |app|
      project = Catalog.projects.find { |p| p.repo == app.uid }
      other = ELSEWHERE.fetch(app.uid, {})
      new(name: project&.name || app.name, href: project&.href || other[:href], logo: project&.logo || other[:logo],
          first_at: first[app.id], last_at: last[app.id])
    end.sort_by(&:last_at).reverse
  end
end
