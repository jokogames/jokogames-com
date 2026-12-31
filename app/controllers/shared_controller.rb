# Files the projects' own pages load from the site (/everfold/, /racing/, ... are static pages served by
# Apache): /shared/joko.css and /shared/joko.js, the site's header, footer and page look, their
# language switch and download table. Cached for an hour only, unlike public/ (a year), so a change
# reaches every page the same day. No sign-in, no browser check.
class SharedController < ActionController::Base
  # A plain public script, like those of public/: Rails' guard against other sites embedding its
  # JavaScript responses is for scripts that carry a visitor's data, which this one never does.
  skip_forgery_protection

  FILES = {
    "joko.js" => [ Rails.root.join("app/shared/joko.js"), "text/javascript" ],
    # The same file this app's own pages get through the asset pipeline.
    "joko.css" => [ Rails.root.join("app/assets/stylesheets/joko.css"), "text/css" ]
  }.freeze

  def show
    path, type = FILES.fetch("#{params[:name]}.#{params[:format]}") { raise ActionController::RoutingError, "Not Found" }
    expires_in 1.hour, public: true
    response.headers["Access-Control-Allow-Origin"] = "*"
    send_file path, type: type, disposition: "inline"
  end

  # Who is signed in, for the header of the projects' pages: {"username": ...}, or {} for a
  # visitor. Same origin only (no CORS header), never cached.
  def me
    session = Session.find_by(id: cookies.signed[:session_id]) if cookies.signed[:session_id]
    response.headers["Cache-Control"] = "no-store"
    render json: session ? { username: session.user.username } : {}
  end
end
