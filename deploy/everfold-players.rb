# Run every five minutes by cron on the server, as the Everfold server's own user (see
# deploy/remote.sh):  ruby everfold-players.rb <galaxy save> <output>
# Writes the few figures the account page shows, per player, so that the site never reads the save
# itself. Neither friends nor whereabouts are written.
require "json"

save, output = ARGV
galaxy = JSON.parse(File.read(save))
fleet = galaxy.fetch("ships", {}).values.group_by { |ship| ship["owner"] }

players = galaxy.fetch("players").reject { |_, player| player["bot"] }.to_h do |name, player|
  bases, ships = fleet.fetch(name, []).partition { |ship| ship["base"] }
  [ name, {
    ore: player.fetch("ore", 0), photons: player.fetch("photons", 0), merit: player.fetch("merit", 0),
    quests: player.fetch("quests_done", []).size, ships: ships.map { |ship| ship["name"] }, bases: bases.size
  } ]
end

# Renamed over the old one: the site never sees half a file, and a failure above keeps the old one.
File.write("#{output}.new", JSON.generate(players))
File.rename("#{output}.new", output)
