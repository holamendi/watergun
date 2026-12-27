module NavigationHelper
  # The current server's projects with their apps, for the sidebar and search.
  def navigation_projects
    @navigation_projects ||= Current.server ? Project.for_navigation(Current.server) : []
  end

  # icon: takes a name from IconHelper::ICON_PATHS, or ready-made markup such as a status_icon.
  def nav_item(text, path, icon: nil, current: false, trailing: nil)
    icon = self.icon(icon, size: 17) if icon.is_a?(Symbol)

    link_to path, class: "nav-item", aria: {current: ("page" if current)} do
      concat icon
      concat tag.span(text, class: "nav-item-label")
      concat trailing
    end
  end

  def tab_bar_item(text, path, icon:, current: false)
    link_to path, class: "tab-bar-item", aria: {current: ("page" if current)} do
      concat self.icon(icon, size: 20)
      concat text
    end
  end

  # What a page belongs to, above its title. items: [[text, path]]
  def breadcrumbs(*items)
    links = items.map { |text, path| link_to(text, path, class: "hover:text-text-primary") }
    tag.nav(safe_join(links, icon(:chevron_right, size: 12)), class: "breadcrumbs", "aria-label": "Breadcrumb")
  end

  # items: [[text, path, current, {link options}]]
  def tab_nav(items, label:)
    tag.nav(class: "tabs", "aria-label": label) { nav_links(items, "tab") }
  end

  def side_nav(items, label:)
    tag.nav(class: "side-nav", "aria-label": label) { nav_links(items, "side-nav-item") }
  end

  private

  def nav_links(items, css_class)
    safe_join(items.map do |text, path, current, options = {}|
      link_to text, path, class: css_class, aria: {current: ("page" if current)}, **options
    end)
  end
end
