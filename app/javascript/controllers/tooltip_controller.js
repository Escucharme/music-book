import { Controller } from "@hotwired/stimulus"

// Bootstrap tooltip: shows the element's title on hover
// Below the element by default, or where data-bs-placement says ("left", "top"…)
export default class extends Controller {
  connect() {
    const placement = this.element.dataset.bsPlacement || "bottom"
    // "hover" only: with the default "hover focus", the bubble stays after a click (the button keeps the focus)
    this.tooltip = new window.bootstrap.Tooltip(this.element, { placement, trigger: "hover" })
    // A click hides the bubble (e.g. "Back to top 10" hides its own panel: the mouse never "leaves" it)
    this.hide = () => this.tooltip.hide()
    this.element.addEventListener("click", this.hide)
  }

  disconnect() {
    this.element.removeEventListener("click", this.hide)
    this.tooltip.dispose()
  }
}
