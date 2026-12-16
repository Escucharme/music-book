import { Controller } from "@hotwired/stimulus"

// Navbar search: while typing, only the chosen filter stays in the bar.
// A click on it shows all the filters again, to change it without erasing the search.
export default class extends Controller {
  static targets = ["input"]

  connect() {
    this.toggle()
  }

  // Text in the field: "typing" mode (the other filters are hidden by the CSS)
  toggle() {
    this.element.classList.toggle("is-typing", this.inputTarget.value.trim() !== "")
    this.close()
  }

  // Click on the chosen filter while typing: show all the filters
  open(event) {
    if (!this.element.classList.contains("is-typing")) return
    if (this.element.classList.contains("show-filters")) return

    const radio = document.getElementById(event.currentTarget.htmlFor)
    if (radio && radio.checked) {
      event.preventDefault()
      this.element.classList.add("show-filters")
    }
  }

  // A filter was chosen: hide the other ones again
  close() {
    this.element.classList.remove("show-filters")
  }
}
