# What a player has done in Everfold, from the summary made every five minutes on the server by
# deploy/everfold-players.rb. The game does not know the site's accounts: players tell the account
# page the name they play under.
class Everfold
  Player = Data.define(:ore, :photons, :merit, :quests, :ships, :bases)
  # The game's own rule (is_valid_name, crates/protocol/src/lib.rs).
  NAME_FORMAT = /\A[[:alnum:]_-]+\z/
  NAME_LENGTH = 3..24

  class << self
    def path = ENV.fetch("EVERFOLD_PLAYERS_PATH", "/var/lib/jokogames-com/everfold-players.json")

    # nil when nobody plays under that name, or when there is no summary to read.
    def player(name)
      figures = JSON.parse(File.read(path))[name]
      Player.new(**figures.symbolize_keys.slice(*Player.members)) if figures
    rescue SystemCallError, JSON::ParserError, ArgumentError => problem
      Rails.logger.warn("Everfold summary unreadable: #{problem.message}")
      nil
    end
  end
end
