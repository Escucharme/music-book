module ApplicationHelper
  def nav_link_class(path)
    active = current_page?(path) || (path != root_path && request.path.start_with?(path))

    if active
      "nav-link active border border-primary rounded-pill px-3"
    else
      "nav-link px-3"
    end
  end
end
