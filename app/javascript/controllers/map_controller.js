import { Controller } from "@hotwired/stimulus"
import mapboxgl from "mapbox-gl"

export default class extends Controller {
  static targets = ["container", "list", "template", "listPanel", "detail", "genre", "period", "title"]
  static values = { token: String, url: String, latitude: Number, longitude: Number, songId: Number } // 6b: songId

  connect() {
    mapboxgl.accessToken = this.tokenValue
    this.markers = []
    this.songs = []
    this.selectedId = null

    this.map = new mapboxgl.Map({
      container: this.containerTarget,
      style: "mapbox://styles/mapbox/streets-v12",
      center: [this.longitudeValue, this.latitudeValue],
      zoom: 12
    })

    this.map.addControl(new mapboxgl.NavigationControl())

    // 6b: open a song directly if the URL has ?song_id=…
    this.map.on("load", () => {
      if (this.songIdValue) {
        this.openSong(this.songIdValue, { fit: true })
      } else {
        this.loadSongs()
      }
    })
    this.map.on("moveend", () => {
      if (!this.selectedId) this.loadSongs()
    })
    this.map.on("click", (event) => this.closeOnMapClick(event))

    if (!this.songIdValue) this.centerOnUser() // 6b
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

  // ---------- TOP 10 ----------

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

    this.songs = await response.json()
    this.showMarkers()
    this.showList()
  }

  showMarkers() {
    this.removeMarkers() // 6b

    this.markers = this.songs.map((song, index) => {
      const element = document.createElement("div")
      element.className = "badge rounded-pill bg-primary fs-6 shadow"
      element.style.cursor = "pointer"
      element.textContent = index + 1
      element.addEventListener("click", () => this.selectSong(song, index))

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

      item.querySelector('[data-field="stats"]').textContent =
        `${song.plays} plays · ${song.listeners} listeners`
      item.querySelector('[data-field="rank"]').textContent = index + 1
      item.querySelector('[data-field="title"]').textContent = song.title
      item.querySelector('[data-field="artist"]').textContent = song.artist


      if (song.cover_url) {
        const cover = item.querySelector('[data-field="cover"]')
        cover.src = song.cover_url
        cover.classList.remove("d-none")
      }

      item.classList.add("list-group-item-action")
      item.style.cursor = "pointer"
      item.addEventListener("click", () => this.selectSong(song, index, true))

      this.listTarget.appendChild(item)
    })
  }

  // ---------- SONG PANEL ----------

  // Click on a marker or a list item
  selectSong(song, index, fly = false) {
    this.openSong(song.id, { rank: index + 1 }) // 6b
    if (fly) {
      this.map.flyTo({ center: [song.lng, song.lat], zoom: Math.max(this.map.getZoom(), 13) })
    }
  }

  // load the full song info from Rails and show it
  async openSong(id, { rank = null, fit = false } = {}) {
    this.selectedId = id

    const params = new URLSearchParams({ period: this.periodTarget.value })
    const response = await fetch(`/around_me/songs/${id}?${params}`, {
      headers: { Accept: "application/json" }
    })
    if (!response.ok) return this.backToList()

    const song = await response.json()
    if (this.selectedId !== id) return // another song was clicked meanwhile

    this.fillDetail(song, rank)
    this.listPanelTarget.classList.add("d-none")
    this.detailTarget.classList.remove("d-none")
    this.showSpots(song.spots, fit)

    history.replaceState(null, "", `/around_me?song_id=${id}`)
  }

  fillDetail(song, rank) {
    const field = (name) => this.detailTarget.querySelector(`[data-field="${name}"]`)

    // Rank only when we come from the top 10
    field("rank").textContent = rank ? `#${rank}` : ""
    field("rank").classList.toggle("d-none", !rank)

    field("title").textContent = song.title
    field("artist").textContent = song.artist
    field("artist").href = `/artists/${encodeURIComponent(song.artist)}`
    field("genre").textContent = song.genre || "Unknown genre"
    field("plays").textContent = song.plays
    field("listeners").textContent = song.listeners
    field("period").textContent = this.periodTarget.selectedOptions[0].text

    const cover = field("cover")
    if (song.cover_url) {
      cover.src = song.cover_url
      cover.classList.remove("d-none")
    } else {
      cover.classList.add("d-none")
    }

    // Friends
    const friends = field("friends")
    friends.innerHTML = ""
    if (song.friends.length === 0) {
      friends.innerHTML = '<small class="text-muted">None of your friends played it yet.</small>'
    } else {
      song.friends.forEach((username) => {
        const badge = document.createElement("span")
        badge.className = "badge rounded-pill bg-primary-subtle text-primary-emphasis"
        badge.textContent = `@${username}`
        friends.appendChild(badge)
      })
    }

    // Links
    field("spotify").href = song.spotify_url
    const lastfm = field("lastfm")
    lastfm.classList.toggle("d-none", !song.lastfm_url)
    if (song.lastfm_url) lastfm.href = song.lastfm_url

        // "Add to playlist": tell the form which song to add
    const addForm = this.detailTarget.querySelector("[data-add-to-playlist]")
    if (addForm) {
      addForm.querySelector('[data-song-field="song_id"]').value = song.id
    }

        // "Set as BeMusic": tell the form which song to post
    const beMusicField = this.detailTarget.querySelector('[data-song-field="be_music_song_id"]')
    if (beMusicField) beMusicField.value = song.id

        // "Post it": link to the new post page with this song
    const postLink = this.detailTarget.querySelector('[data-field="post_link"]')
    if (postLink) postLink.href = `/posts?song_id=${song.id}`
  }

  //red circles where the song is played (bigger = more plays)
  showSpots(spots, fit) {
    this.removeMarkers()

    const maxPlays = Math.max(...spots.map((spot) => spot.plays), 1)

    this.markers = spots.map((spot) => {
      const size = 14 + Math.round((spot.plays / maxPlays) * 26) // from 14px to 40px

      const element = document.createElement("div")
      element.className = "rounded-circle bg-danger opacity-75 border border-2 border-white shadow"
      element.style.width = `${size}px`
      element.style.height = `${size}px`
      element.style.cursor = "pointer"

      const popup = new mapboxgl.Popup({ offset: 10 }).setText(`${spot.plays} plays here`)

      return new mapboxgl.Marker(element)
        .setLngLat([spot.lng, spot.lat])
        .setPopup(popup)
        .addTo(this.map)
    })

    if (fit && spots.length > 0) {
      const bounds = new mapboxgl.LngLatBounds()
      spots.forEach((spot) => bounds.extend([spot.lng, spot.lat]))
      this.map.fitBounds(bounds, { padding: 60, maxZoom: 14 })
    }
  }

  backToList() {
    this.selectedId = null
    this.detailTarget.classList.add("d-none")
    this.listPanelTarget.classList.remove("d-none")
    history.replaceState(null, "", "/around_me") // 6b
    this.loadSongs()
  }

  closeOnMapClick(event) {
    if (event.originalEvent.target.closest(".mapboxgl-marker")) return
    this.closeDetail()
  }

  closeDetail() {
    if (this.selectedId) this.backToList()
  }

  // ---------- FILTERS ----------

  filter() {
    this.updateTitle()
    this.backToList()
  }

  updateTitle() {
    const parts = ["Top 10"]
    if (this.genreTarget.value) parts.push(this.genreTarget.selectedOptions[0].text)
    parts.push(this.periodTarget.selectedOptions[0].text)
    this.titleTarget.textContent = parts.join(" · ")
  }

  // ---------- HELPERS ----------

  // remove every marker (top 10 badges or song spots)
  removeMarkers() {
    this.markers.forEach((marker) => marker.remove())
    this.markers = []
  }
}
