import { Controller } from "@hotwired/stimulus"

// Copies a text (e.g. my profile link) and shows "Copied!" for 2 seconds
// <div data-controller="clipboard" data-clipboard-text-value="https://...">
//   <button data-action="clipboard#copy" data-clipboard-target="button">Copy link</button>
export default class extends Controller {
  static targets = ["button"]
  static values = { text: String }

  async copy() {
    try {
      await navigator.clipboard.writeText(this.textValue)
    } catch {
      return // copy refused by the browser: nothing to show
    }
    const original = this.buttonTarget.innerHTML
    this.buttonTarget.innerHTML = '<i class="fa-solid fa-check" aria-hidden="true"></i> Copied!'
    clearTimeout(this.timeout)
    this.timeout = setTimeout(() => { this.buttonTarget.innerHTML = original }, 2000)
  }

  disconnect() {
    clearTimeout(this.timeout)
  }
}
