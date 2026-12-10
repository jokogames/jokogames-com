module ApplicationHelper
  # The header's tabs: the home page and its sections. On the home page the tabs controller moves
  # the highlight as the visitor scrolls; elsewhere the section of the current page is lit.
  def nav_tabs
    home = current_page?(root_path)
    [
      { key: "home", href: root_path, section: "top", current: home },
      { key: "games", href: root_path(anchor: "games"), section: "games" },
      { key: "tools", href: root_path(anchor: "tools"), section: "tools" },
      { key: "addons", href: root_path(anchor: "addons"), section: "addons", current: controller_name == "addons" },
      { key: "about", href: root_path(anchor: "about"), section: "about" }
    ]
  end
end
