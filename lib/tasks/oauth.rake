namespace :oauth do
  desc "Create or update the OAuth clients listed in config/oauth_clients.yml"
  task sync_clients: :environment do
    YAML.load_file(Rails.root.join("config/oauth_clients.yml")).each do |uid, attrs|
      app = Doorkeeper::Application.find_or_initialize_by(uid: uid)
      app.update!(
        name: attrs.fetch("name"),
        redirect_uri: attrs.fetch("redirect_uris").join("\n"),
        scopes: attrs.fetch("scopes", "openid profile email"),
        confidential: false
      )
      puts "#{uid}: #{app.previously_new_record? ? "created" : "up to date"}"
    end
  end
end
