import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["cover", "label", "title", "artist", "add"]
  static values = { url: String, prefix: String }

  connect() {
    this.refresh()
    this.timer = setInterval(() => this.refresh(), 15000)
  }

  disconnect() {
    clearInterval(this.timer)
  }

  async refresh() {
    const response = await fetch(this.urlValue, { headers: { Accept: "application/json" } })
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
