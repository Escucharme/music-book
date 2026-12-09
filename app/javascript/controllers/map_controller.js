import { Controller } from "@hotwired/stimulus"
import mapboxgl from "mapbox-gl"

export default class extends Controller {
  static targets = ["container", "list", "template", "listPanel", "detail", "genre", "period", "title"]
  static values = { token: String, url: String, latitude: Number, longitude: Number }

  connect() {
    mapboxgl.accessToken = this.tokenValue
    this.markers = []
    this.songs = []          // NEW: songs currently shown
    this.selectedId = null   // NEW: id of the selected song (null = top 10 view)

    this.map = new mapboxgl.Map({
      container: this.containerTarget,
      style: "mapbox://styles/mapbox/streets-v12",
      center: [this.longitudeValue, this.latitudeValue],
      zoom: 12
    })

    this.map.addControl(new mapboxgl.NavigationControl())

    this.map.on("load", () => this.loadSongs())
    this.map.on("moveend", () => {
      if (!this.selectedId) this.loadSongs() // NEW: freeze the top while a song is open
    })
    this.map.on("click", (event) => this.closeOnMapClick(event))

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

  async loadSongs() {
    const bounds = this.map.getBounds()
    const params = new URLSearchParams({
      north: bounds.getNorth(),
      south: bounds.getSouth(),
      east: bounds.getEast(),
      west: bounds.getWest(),
      genre: this.genreTarget.value,
      period: this.periodTarget.value
    })

    const response = await fetch(`${this.urlValue}?${params}`, {
      headers: { Accept: "application/json" }
    })
    if (!response.ok) return

    this.songs = await response.json() // NEW: stored in this.songs
    this.showMarkers()
    this.showList()
  }

  showMarkers() {
    this.markers.forEach((marker) => marker.remove())

    this.markers = this.songs.map((song, index) => {
      const element = document.createElement("div")
      element.className = "badge rounded-pill bg-primary fs-6 shadow"
      element.style.cursor = "pointer"
      element.textContent = index + 1
      element.addEventListener("click", () => this.selectSong(song, index)) // NEW

      return new mapboxgl.Marker(element)
        .setLngLat([song.lng, song.lat])
        .addTo(this.map)
    })
  }

  showList() {
    this.listTarget.innerHTML = ""

    if (this.songs.length === 0) {
      this.listTarget.innerHTML =
      '<li class="list-group-item text-muted">No songs match these filters in this area. Try zooming out or changing filters.</li>'
      return
    }

    this.songs.forEach((song, index) => {
      const item = this.templateTarget.content.firstElementChild.cloneNode(true)

      item.querySelector('[data-field="rank"]').textContent = index + 1
      item.querySelector('[data-field="title"]').textContent = song.title
      item.querySelector('[data-field="artist"]').textContent = song.artist
      item.querySelector('[data-field="stats"]').textContent =
        `${song.plays} plays · ${song.listeners} listeners`

      if (song.cover_url) {
        const cover = item.querySelector('[data-field="cover"]')
        cover.src = song.cover_url
        cover.classList.remove("d-none")
      }

      item.classList.add("list-group-item-action")                    // NEW
      item.style.cursor = "pointer"                                   // NEW
      item.addEventListener("click", () => this.selectSong(song, index, true)) // NEW

      this.listTarget.appendChild(item)
    })
  }

  // NEW: open the song panel
  selectSong(song, index, fly = false) {
    this.selectedId = song.id
    this.fillDetail(song, index)

    this.listPanelTarget.classList.add("d-none")
    this.detailTarget.classList.remove("d-none")
    this.highlightMarkers()

    if (fly) {
      this.map.flyTo({ center: [song.lng, song.lat], zoom: Math.max(this.map.getZoom(), 14) })
    }
  }

  // NEW: write the song info into the panel
  fillDetail(song, index) {
    const field = (name) => this.detailTarget.querySelector(`[data-field="${name}"]`)

    field("rank").textContent = `#${index + 1}`
    field("title").textContent = song.title
    field("artist").textContent = song.artist
    field("genre").textContent = song.genre || "Unknown genre"
    field("plays").textContent = song.plays
    field("listeners").textContent = song.listeners

    const cover = field("cover")
    if (song.cover_url) {
      cover.src = song.cover_url
      cover.classList.remove("d-none")
    } else {
      cover.classList.add("d-none")
    }
  }

  // NEW: back to the top 10
  backToList() {
    this.selectedId = null
    this.detailTarget.classList.add("d-none")
    this.listPanelTarget.classList.remove("d-none")
    this.loadSongs()
  }

    // Click on an empty part of the map → close the song panel
  closeOnMapClick(event) {
    if (event.originalEvent.target.closest(".mapboxgl-marker")) return
    this.closeDetail()
  }

  // Close the song panel only if one is open
  closeDetail() {
    if (this.selectedId) this.backToList()
  }

    // Called when a filter changes
  filter() {
    this.updateTitle()
    this.backToList()
  }

  // "Top 10 in this area" → "Top 10 · Pop · Today"
  updateTitle() {
    const parts = ["Top 10"]
    if (this.genreTarget.value) parts.push(this.genreTarget.selectedOptions[0].text)
    parts.push(this.periodTarget.selectedOptions[0].text)
    this.titleTarget.textContent = parts.join(" · ")
  }

  // NEW: selected marker in red, others in blue
  highlightMarkers() {
    this.markers.forEach((marker, index) => {
      const selected = this.songs[index].id === this.selectedId
      marker.getElement().classList.toggle("bg-danger", selected)
      marker.getElement().classList.toggle("bg-primary", !selected)
    })
  }
}
