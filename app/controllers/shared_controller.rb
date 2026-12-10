# Files the projects' own pages load from the site (/rts/, /mmo/, ... are static pages served by
# Apache): /shared/joko.js, their language switch and download table. Cached for an hour only, unlike
# public/ (a year), so a change reaches every page the same day. No sign-in, no browser check.
class SharedController < ActionController::Base
  # A plain public script, like those of public/: Rails' guard against other sites embedding its
  # JavaScript responses is for scripts that carry a visitor's data, which this one never does.
  skip_forgery_protection

  FILES = { "joko.js" => [ Rails.root.join("app/shared/joko.js"), "text/javascript" ] }.freeze

  def show
    path, type = FILES.fetch("#{params[:name]}.#{params[:format]}") { raise ActionController::RoutingError, "Not Found" }
    expires_in 1.hour, public: true
    response.headers["Access-Control-Allow-Origin"] = "*"
    send_file path, type: type, disposition: "inline"
  end
end
