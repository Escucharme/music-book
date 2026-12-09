import { Controller } from "@hotwired/stimulus"
import mapboxgl from "mapbox-gl"

export default class extends Controller {
  static values = { token: String, latitude: Number, longitude: Number }

  connect() {
    mapboxgl.accessToken = this.tokenValue

    this.map = new mapboxgl.Map({
      container: this.element,
      style: "mapbox://styles/mapbox/streets-v12",
      center: [this.longitudeValue, this.latitudeValue], // profile position or Brussels
      zoom: 12
    })

    this.map.addControl(new mapboxgl.NavigationControl())
    this.centerOnUser()
  }

  disconnect() {
    this.map.remove()
  }

  centerOnUser() {
    if (!navigator.geolocation) return

    navigator.geolocation.getCurrentPosition((position) => {
      this.map.flyTo({
        center: [position.coords.longitude, position.coords.latitude],
        zoom: 13
      })
    })
  }
}
