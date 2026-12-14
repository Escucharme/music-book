import { Controller } from "@hotwired/stimulus"

// Closes a BeMusic pop-up by itself after 5 seconds, like a story
export default class extends Controller {
  static targets = ["close"]

  connect() {
    this.element.addEventListener("shown.bs.modal", () => this.start())
    this.element.addEventListener("hidden.bs.modal", () => this.stop())
  }

  start() {
    this.timer = setTimeout(() => this.closeTarget.click(), 5000)
  }

  stop() {
    clearTimeout(this.timer)
  }
}
