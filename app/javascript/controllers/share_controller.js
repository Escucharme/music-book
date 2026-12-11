import { Controller } from "@hotwired/stimulus"

// "+ Share a song": puts the cursor in the navbar search bar
export default class extends Controller {
  focusSearch() {
    const search = document.getElementById("navbar-search")
    if (!search) return

    window.scrollTo({ top: 0, behavior: "smooth" })
    search.placeholder = "Search a song to share…"
    search.focus()
  }
}
