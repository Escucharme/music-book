module ApplicationHelper
  def nav_link_class(path)
    if current_page?(path)
      "nav-link active border border-primary rounded-pill px-3"
    else
      "nav-link px-3"
    end
  end
end
