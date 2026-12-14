import { Controller } from "@hotwired/stimulus"

// Puts the cursor in the navbar search bar, with a hint
export default class extends Controller {
  static values = { placeholder: { type: String, default: "Search a song to share…" } }

  focusSearch() {
    const search = document.getElementById("navbar-search")
    if (!search) return

    window.scrollTo({ top: 0, behavior: "smooth" })
    search.placeholder = this.placeholderValue
    search.focus()
  }
}
