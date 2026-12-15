module ApplicationHelper
  def nav_link_class(path)
    active = current_page?(path) || (path != root_path && request.path.start_with?(path))

    if active
      "nav-link active border border-primary rounded-pill px-3 bg-primary-subtle"
    else
      "nav-link px-3"
    end
  end

  # Grey artist name that opens the artist page (underlined on hover)
  ARTIST_LINK_CLASS = "link-secondary link-underline-opacity-0 link-underline-opacity-75-hover".freeze

  def artist_link(name)
    return if name.blank?

    link_to name, artist_path(name), class: ARTIST_LINK_CLASS, data: { turbo_frame: "_top" }
  end

  # Font Awesome icon, with an optional text and size: icon("pen", "Edit") / icon("music", size: "lg")
  def icon(name, text = nil, style: "solid", size: nil)
    classes = ["fa-#{style}", "fa-#{name}", ("fa-#{size}" if size)].compact
    icon_tag = tag.i(class: classes, aria: { hidden: true })
    text ? safe_join([icon_tag, " ", text]) : icon_tag
  end
end
