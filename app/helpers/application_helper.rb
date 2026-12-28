module ApplicationHelper
  # The header's tabs: the home page and its sections. On the home page the tabs controller moves
  # the highlight as the visitor scrolls.
  def nav_tabs
    [
      { key: "home", href: root_path, section: "top", current: current_page?(root_path) },
      { key: "projects", href: root_path(anchor: "projects"), section: "projects" },
      { key: "about", href: root_path(anchor: "about"), section: "about" }
    ]
  end
end
