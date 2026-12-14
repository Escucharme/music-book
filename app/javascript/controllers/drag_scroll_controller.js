import { Controller } from "@hotwired/stimulus"

// Lets you scroll a horizontal list by dragging it with the mouse
export default class extends Controller {
  start(event) {
    // Stops the browser from dragging the photo or the link itself (which would block our scroll)
    event.preventDefault()

    this.isDown = true
    this.dragged = false
    this.startX = event.pageX
    this.startScroll = this.element.scrollLeft
    this.element.style.cursor = "grabbing"
  }

  move(event) {
    if (!this.isDown) return

    const distance = event.pageX - this.startX
    if (Math.abs(distance) > 5) this.dragged = true

    event.preventDefault()
    this.element.scrollLeft = this.startScroll - distance
  }

  stop() {
    this.isDown = false
    this.element.style.cursor = "grab"
  }

  // After a drag, don't open the album we released the mouse on
  preventClickAfterDrag(event) {
    if (!this.dragged) return

    event.preventDefault()
    event.stopPropagation()
    this.dragged = false
  }
}
