import { Controller } from "@hotwired/stimulus"
import mapboxgl from "mapbox-gl"

export default class extends Controller {
  static targets = ["container", "list", "template", "listPanel", "detail", "genre", "artist", "period", "title", "mode", "clearArtist"]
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
        this.openSong(this.songIdValue)
      } else {
        this.loadSongs()
      }
    })
    this.map.on("moveend", () => {
      if (!this.selectedId) this.loadSongs()
    })
    this.map.on("click", (event) => this.closeOnMapClick(event))

    this.centerOnUser() // 6b
    this.updateTitle() // title + "All artists" button when coming from an artist page
  }

  disconnect() {
    this.map.remove()
  }

  // Fly to my position right away (last known one, or the one saved in my profile),
  // then ask the browser for my real position and fly there when it answers
  centerOnUser() {
    if (this.selectedId && this.songSpots) this.showSpots(this.songSpots, false) // back to the precise spots
    const known = this.lastPosition || [this.longitudeValue, this.latitudeValue]
    this.map.flyTo({ center: known, zoom: 13 })

    if (!navigator.geolocation) return

    navigator.geolocation.getCurrentPosition(
      (position) => {
        this.lastPosition = [position.coords.longitude, position.coords.latitude]
        this.map.flyTo({ center: this.lastPosition, zoom: 13 })
      },
      () => { }, // location refused or unavailable: we stay on the known position
      { maximumAge: 10 * 60 * 1000, timeout: 5000 } // a position from the last 10 minutes is good enough
    )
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
      artist: this.artistTarget.value,
      period: this.periodTarget.value,
      mode: this.mode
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
      const element = this.markerElement(song, index + 1)
      element.addEventListener("click", () => this.select(song, index))

      return new mapboxgl.Marker(element)
        .setLngLat([song.lng, song.lat])
        .addTo(this.map)
    })
  }

  // Cover (song) or round photo (artist) with the rank in the corner
  markerElement(item, rank) {
    const picture = item.cover_url || item.picture_url
    const element = document.createElement("div")
    element.style.cursor = "pointer"

    // No picture: the old blue badge
    if (!picture) {
      element.className = "badge rounded-pill bg-primary fs-6 shadow"
      element.textContent = rank
      return element
    }

    // position-relative goes on an inner div: on the marker itself it would break Mapbox's positioning
    element.innerHTML = `
      <img src="${picture}" width="44" height="44" alt="" draggable="false"
           class="rounded-circle border border-2 border-white shadow d-block" style="object-fit: cover;">
    `
    return element
  }

  showList() {
    this.listTarget.innerHTML = ""

    if (this.songs.length === 0) {
      this.listTarget.innerHTML =
        '<li class="list-group-item text-muted">Nothing matches these filters in this area. Try zooming out or changing filters.</li>'
      return
    }

    this.songs.forEach((song, index) => {
      const item = this.templateTarget.content.firstElementChild.cloneNode(true)

      item.querySelector('[data-field="stats"]').textContent =
        `${song.plays} plays · ${song.listeners} listeners`
      item.querySelector('[data-field="rank"]').textContent = index + 1
      // Artists mode: name + round photo. Songs mode: title + artist + cover
      item.querySelector('[data-field="title"]').textContent = song.title || song.name
      item.querySelector('[data-field="artist"]').textContent = song.artist || ""

      const picture = song.cover_url || song.picture_url
      if (picture) {
        const cover = item.querySelector('[data-field="cover"]')
        cover.src = picture
        cover.classList.toggle("rounded-circle", this.mode === "artists")
        cover.classList.remove("d-none")
      }

      item.classList.add("list-group-item-action")
      item.style.cursor = "pointer"
      item.addEventListener("click", () => this.select(song, index, true))

      this.listTarget.appendChild(item)
    })
  }

  // Click on a marker or a list item: a song opens its panel, an artist shows their top songs
  select(item, index, fly = false) {
    if (this.mode === "artists") return this.selectArtist(item)
    this.selectSong(item, index, fly)
  }

  // ---------- ARTISTS ----------

  get mode() {
    return this.modeTargets.find((input) => input.checked).value
  }

  changeMode() {
    this.artistTarget.value = "" // an artist filter only makes sense for songs
    this.filter()
  }

  // Switch to Songs, filtered on this artist, and fly to where they are listened to
  selectArtist(artist) {
    this.modeTargets.find((input) => input.value === "songs").checked = true
    this.artistTarget.value = artist.name
    this.map.flyTo({ center: [artist.lng, artist.lat], zoom: Math.max(this.map.getZoom(), 13) })
    this.filter()
  }

  clearArtist() {
    this.artistTarget.value = ""
    this.filter()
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


    // Hint when the song can't be seen on the map near me
    this.songSpots = song.spots
    const hint = field("nearby-hint")
    const showWhere = field("show-where")

    if (song.nearby_spots) {
      hint.classList.add("d-none")
    } else if (song.nearby_plays > 0) {
      field("nearby-text").textContent = "Played near you, but by too few people to show on the map."
      this.zoomSpots = song.nearby_wide_spots
      showWhere.textContent = "Show area →"
      showWhere.classList.toggle("d-none", this.zoomSpots.length === 0)
      hint.classList.remove("d-none")
    } else {
      field("nearby-text").textContent = "Not played near you."
      this.zoomSpots = song.wide_spots
      showWhere.textContent = "Show where →"
      showWhere.classList.toggle("d-none", this.zoomSpots.length === 0)
      hint.classList.remove("d-none")
    }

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

    // "+" menu (playlist, post, BeMusic): tell the form which song to add
    const addForm = this.detailTarget.querySelector("[data-add-to-playlist]")
    if (addForm) {
      addForm.querySelector('[data-song-field="song_id"]').value = song.id
    }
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

  // "Show where": zoom out until I and the places where the song was played are on the map
  showWhere() {
    this.showSpots(this.zoomSpots, false)
    const me = this.lastPosition || [this.longitudeValue, this.latitudeValue]
    const bounds = new mapboxgl.LngLatBounds()
    bounds.extend(me)
    this.zoomSpots.forEach((spot) => bounds.extend([spot.lng, spot.lat]))
    this.map.fitBounds(bounds, { padding: 60, maxZoom: 14 })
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
    const parts = [this.mode === "artists" ? "Top 10 artists" : "Top 10"]
    if (this.genreTarget.value) parts.push(this.genreTarget.selectedOptions[0].text)
    if (this.artistTarget.value) parts.push(this.artistTarget.value)
    parts.push(this.periodTarget.selectedOptions[0].text)
    this.titleTarget.textContent = parts.join(" · ")
    this.clearArtistTarget.classList.toggle("d-none", !this.artistTarget.value)
  }

  // ---------- HELPERS ----------

  // remove every marker (top 10 badges or song spots)
  removeMarkers() {
    this.markers.forEach((marker) => marker.remove())
    this.markers = []
  }
}
