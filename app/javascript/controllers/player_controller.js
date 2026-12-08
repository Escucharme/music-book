import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["cover", "label", "title", "artist"]
  static values = { url: String, prefix: String }

  connect() {
    this.refresh()
    this.timer = setInterval(() => this.refresh(), 20000) // toutes les 20 s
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
    if (!data.connected) return this.showMessage("Aucun compte Last.fm connecté")
    if (!data.track) return this.showMessage("Rien en écoute")

    const track = data.track
    this.labelTarget.textContent = track.playing ? this.prefixValue : "Écouté récemment"
    this.titleTarget.textContent = track.title
    this.artistTarget.textContent = track.artist

    if (track.cover_url) {
      this.coverTarget.src = track.cover_url
      this.coverTarget.classList.remove("d-none")
    } else {
      this.coverTarget.classList.add("d-none")
    }
  }

  showMessage(text) {
    this.labelTarget.textContent = text
    this.titleTarget.textContent = ""
    this.artistTarget.textContent = ""
    this.coverTarget.classList.add("d-none")
  }
}
