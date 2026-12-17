import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["cover", "label", "title", "artist", "add"]
  static values = { url: String, prefix: String, share: Boolean }

  connect() {
    // A cover link that doesn't work: hide the image (instead of the broken "Cover" icon)
    this.coverTarget.addEventListener("error", () => this.coverTarget.classList.add("d-none"))
    this.locate()
    this.refresh()
    this.timer = setInterval(() => this.refresh(), 15000)
  }

  // Asks the browser where I am (only if I share), rounded to about 1 km
  locate() {
    if (!this.shareValue || !navigator.geolocation) return

    navigator.geolocation.watchPosition((position) => {
      this.latitude = position.coords.latitude.toFixed(2)
      this.longitude = position.coords.longitude.toFixed(2)
    })
  }

  disconnect() {
    clearInterval(this.timer)
  }

  async refresh() {
    const url = new URL(this.urlValue, window.location.origin)
    if (this.latitude) {
      url.searchParams.set("latitude", this.latitude)
      url.searchParams.set("longitude", this.longitude)
    }
    const response = await fetch(url, { headers: { Accept: "application/json" } })
    if (!response.ok) return
    this.display(await response.json())
  }

  display(data) {
    if (!data.connected) return this.showMessage("No Last.fm account connected")
    if (!data.track) return this.showMessage("Nothing playing")

    const track = data.track
    this.labelTarget.textContent = track.playing ? this.prefixValue : "Recently played"
    this.titleTarget.textContent = track.title
    this.artistTarget.textContent = track.artist
    this.artistTarget.href = `/artists/${encodeURIComponent(track.artist)}`

    if (track.cover_url) {
      this.coverTarget.src = track.cover_url
      this.coverTarget.classList.remove("d-none")
    } else {
      this.coverTarget.classList.add("d-none")
    }

    this.fillAddToPlaylist(track)
  }

  showMessage(text) {
    this.labelTarget.textContent = text
    this.titleTarget.textContent = ""
    this.artistTarget.textContent = ""
    this.artistTarget.removeAttribute("href")
    this.coverTarget.classList.add("d-none")
    if (this.hasAddTarget) this.addTarget.classList.add("d-none")
  }

  fillAddToPlaylist(track) {
    if (!this.hasAddTarget) return

    const field = (name) => this.addTarget.querySelector(`[data-song-field="${name}"]`)
    field("song_id").value = ""
    field("title").value = track.title
    field("artist").value = track.artist
    field("cover_url").value = track.cover_url || ""

    this.addTarget.classList.remove("d-none")
  }
}
