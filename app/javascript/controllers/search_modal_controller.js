import { Controller } from "@hotwired/stimulus"

// Puts the cursor in the search field as soon as the modal is open
export default class extends Controller {
  connect() {
    this.element.addEventListener("shown.bs.modal", () => this.focusInput())
  }

  focusInput() {
    this.element.querySelector('input[type="search"]').focus()
  }
}
