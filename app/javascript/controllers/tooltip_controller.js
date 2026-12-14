import { Controller } from "@hotwired/stimulus"

// Bootstrap tooltip: shows the element's title on hover
export default class extends Controller {
  connect() {
    this.tooltip = new window.bootstrap.Tooltip(this.element, { placement: "bottom" })
  }

  disconnect() {
    this.tooltip.dispose()
  }
}
