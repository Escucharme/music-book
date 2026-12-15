import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  submit(event) {
    clearTimeout(this.timeout)

    const length = event.target.value.trim().length
    if (length === 1) return

    this.timeout = setTimeout(() => {
      this.element.requestSubmit()
    }, 400)
  }
}
