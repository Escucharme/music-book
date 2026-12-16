import { Controller } from "@hotwired/stimulus"

// Closes a BeMusic pop-up by itself after 5 seconds, like a story
export default class extends Controller {
  connect() {
    this.element.addEventListener("shown.bs.modal", () => this.start())
    this.element.addEventListener("hidden.bs.modal", () => this.stop())
  }

  start() {
    this.timer = setTimeout(() => window.bootstrap.Modal.getInstance(this.element)?.hide(), 5000)
  }

  stop() {
    clearTimeout(this.timer)
  }
}
