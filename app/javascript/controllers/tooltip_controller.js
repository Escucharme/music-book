import { Controller } from "@hotwired/stimulus"

// Bootstrap tooltip: shows the element's title on hover
// Below the element by default, or where data-bs-placement says ("left", "top"…)
export default class extends Controller {
  connect() {
    const placement = this.element.dataset.bsPlacement || "bottom"
    this.tooltip = new window.bootstrap.Tooltip(this.element, { placement })
  }

  disconnect() {
    this.tooltip.dispose()
  }
}
