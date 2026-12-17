import { Controller } from "@hotwired/stimulus"
import mapboxgl from "mapbox-gl"

export default class extends Controller {
  static targets = ["container", "list", "template", "listPanel", "detail", "genre", "artist", "period", "title", "mode", "clearArtist", "limit"]
  static values = { token: String, url: String, latitude: Number, longitude: Number, songId: Number, sharing: Boolean } // 6b: songId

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
    this.addCenterButton()

    // 6b: open a song directly if the URL has ?song_id=…
    this.map.on("load", () => {
      this.loadAreas()
      if (this.songIdValue) this.openSong(this.songIdValue)
    })
    // The map moved: the markers stay where they are. We only reload them when the level changes
    // (zoomed out = one per city, zoomed in = one per district). A song is open: new "In this area" numbers
    this.map.on("moveend", () => {
      if (this.selectedId) return this.refreshAreaCounts()
      if (this.levelForZoom() !== this.level) return this.loadAreas()

      // Close enough to see the streets: the district in the middle of the map becomes the selected one
      if (this.map.getZoom() >= this.songsZoom) {
        const closest = this.closestArea()
        if (closest && closest !== this.currentArea) return this.loadArea(closest)
      }
      this.showSongMarkers() // zoomed out a bit: the 10 songs hide, the district's cover comes back
    })
    this.map.on("click", (event) => this.closeOnMapClick(event))
    this.hoverCircles()

    this.centerOnUser() // 6b
    this.updateTitle() // title + "All artists" button when coming from an artist page
  }

  disconnect() {
    this.map.remove()
  }

  // Hover a circle: a bubble like the site's tooltips with the number of plays around there
  hoverCircles() {
    const bubble = new mapboxgl.Popup({ closeButton: false, closeOnClick: false, className: "map-tooltip", offset: 8 })

    this.map.on("mousemove", "areas", (event) => {
      const plays = event.features[0].properties.plays
      this.map.getCanvas().style.cursor = "pointer"
      bubble.setLngLat(event.lngLat)
            .setText(`${plays} ${plays === 1 ? "play" : "plays"} around here`)
            .addTo(this.map)
    })
    this.map.on("mouseleave", "areas", () => {
      this.map.getCanvas().style.cursor = ""
      bubble.remove()
    })
  }

  // "Center on me" button, inside the zoom buttons group (top right of the map)
  addCenterButton() {
    const group = this.map.getContainer().querySelector(".mapboxgl-ctrl-top-right .mapboxgl-ctrl-group")
    if (!group) return

    const button = document.createElement("button")
    button.type = "button"
    button.className = "map-center-button"
    button.title = "Center on me"
    button.setAttribute("aria-label", "Center on me")
    button.dataset.controller = "tooltip"
    button.dataset.bsPlacement = "left"
    button.innerHTML = '<i class="fa-solid fa-location-crosshairs" aria-hidden="true"></i>'
    button.addEventListener("click", () => this.centerOnUser())
    group.appendChild(button)
  }

  // Fly to my position: my live position if I share it (Profile > "Use my live location"),
  // otherwise the neighbourhood saved in my profile
  centerOnUser() {
    this.map.flyTo({ center: this.myPosition(), zoom: 13 })

    if (!this.sharingValue || !navigator.geolocation) return // I don't share: we stay on my neighbourhood

    navigator.geolocation.getCurrentPosition(
      (position) => {
        this.lastPosition = [position.coords.longitude, position.coords.latitude]
        this.showMe()
        this.map.flyTo({ center: this.lastPosition, zoom: 13 })
        // "near me" changed: reload the open song (its hint) or the top 10 (and the header count)
        if (this.selectedId) this.openSong(this.selectedId)
      },
      () => { }, // location refused or unavailable: we stay on the known position
      { maximumAge: 10 * 60 * 1000, timeout: 5000 } // a position from the last 10 minutes is good enough
    )
  }
  // Where I am, as [lng, lat]: my live position if I share it and the browser gave it, otherwise my profile
  myPosition() {
    if (this.sharingValue && this.lastPosition) return this.lastPosition
    return [this.longitudeValue, this.latitudeValue]
  }

  // My position as a blue dot (only when I share my live location). Only I see it, nothing is saved
  showMe() {
    if (!this.sharingValue || !this.lastPosition) return
    if (this.meMarker) return this.meMarker.setLngLat(this.lastPosition) // already there: just move it

    const element = document.createElement("div")
    element.className = "rounded-circle border border-3 border-white shadow"
    element.style.width = "18px"
    element.style.height = "18px"
    element.style.backgroundColor = "#1a73e8"
    element.title = "You are here"

    this.meMarker = new mapboxgl.Marker(element).setLngLat(this.lastPosition).addTo(this.map)
  }

  // My live position for Rails (only if I share it): Rails then uses it instead of my profile
  addMyPosition(params) {
    if (!this.sharingValue || !this.lastPosition) return
    params.set("lng", this.lastPosition[0])
    params.set("lat", this.lastPosition[1])
  }

  // ---------- TOP 10 ----------

  // ---------- AREAS (districts or cities) ----------

  // Zoomed out: one marker per city. Zoomed in: one per district
  levelForZoom() {
    return this.map.getZoom() < 11 ? "city" : "district"
  }

  // Filters sent to Rails (map and panel)
  filterParams() {
    return new URLSearchParams({
      genre: this.genreTarget.value,
      artist: this.artistTarget.value,
      period: this.periodTarget.value,
      mode: this.mode
    })
  }

  // All the areas of this level, with their n°1 (their position never depends on the visible map)
  async loadAreas() {
    this.level = this.levelForZoom()
    const params = this.filterParams()
    params.set("level", this.level)
    this.addMyPosition(params)

    const response = await fetch(`${this.urlValue}?${params}`, { headers: { Accept: "application/json" } })
    if (!response.ok) return

    const data = await response.json()
    this.areas = data.areas
    this.updateListenersNearby(data.listeners_nearby)
    if (!this.selectedId) this.showAreaMarkers()

    // Keep the same area in the panel if it is still there, otherwise the closest one to the middle of the map
    const same = this.areas.find((area) => this.currentArea && area.city === this.currentArea.city &&
                                           area.district === this.currentArea.district)
    this.loadArea(same || this.closestArea())
  }

  closestArea() {
    const { lng, lat } = this.map.getCenter()
    const distance = (area) => (area.lat - lat) ** 2 + ((area.lng - lng) * Math.cos(lat * Math.PI / 180)) ** 2
    return this.areas.reduce((best, area) => (!best || distance(area) < distance(best) ? area : best), null)
  }

  showAreaMarkers() {
    this.removeMarkers()
    this.markers = this.areas.map((area) => {
      const element = this.areaMarker(area)
      element.addEventListener("click", () => this.loadArea(area, { fly: true }))
      area.element = element
      return new mapboxgl.Marker(element).setLngLat([area.lng, area.lat]).addTo(this.map)
    })
    this.highlightArea()
    this.showSongMarkers()
  }

  // Cover (or artist photo) of the area's n°1 + the area's name
  areaMarker(area) {
    const picture = area.top.cover_url || area.top.picture_url
    const element = document.createElement("div")
    element.className = "area-marker"
    element.innerHTML = `
      <div class="area-marker-cover">
        ${picture ? `<img src="${picture}" alt="" draggable="false">` : '<i class="fa-solid fa-music"></i>'}
      </div>
      <div class="area-marker-name"></div>`
    element.querySelector(".area-marker-name").textContent = area.name // textContent: a name is never read as HTML
    element.title = `${area.name} · ${area.listeners} listeners`
    return element
  }

  // The top 10 / 20 / 50 of one area in the panel, and its top 10 on the map
  async loadArea(area, { fly = false } = {}) {
    this.currentArea = area
    this.highlightArea()
    this.updateTitle()
    if (!area) {
      this.songs = []
      this.showSongMarkers()
      return this.showList()
    }

    // Click on an area: zoom on it (a city: down to its districts)
    if (fly) this.map.flyTo({ center: [area.lng, area.lat], zoom: area.district ? 14 : 12 })

    const params = this.filterParams()
    params.set("city", area.city)
    if (area.district) params.set("district", area.district)
    params.set("limit", this.limitTarget.value)

    const response = await fetch(`/around_me/area?${params}`, { headers: { Accept: "application/json" } })
    if (!response.ok || this.currentArea !== area) return // another area was clicked meanwhile

    this.songs = (await response.json()).items
    this.showList()
    this.showSongMarkers()
  }

  // The top 10 of the area on the map (never more, even when the panel shows the top 50).
  // The area's own marker hides: its 10 songs replace it
  showSongMarkers() {
    (this.songMarkers || []).forEach((marker) => marker.remove())
    this.songMarkers = []
    ;(this.areas || []).forEach((area) => {
      if (area.element) area.element.style.visibility = area === this.currentArea && this.showSongs() ? "hidden" : ""
    })
    if (this.selectedId || !this.showSongs()) return

    this.songMarkers = this.songs.slice(0, 10).map((song, index) => {
      const element = this.songMarker(song, index + 1)
      element.addEventListener("click", (event) => {
        event.stopPropagation() // not a click on the map
        this.select(song, index)
      })
      return new mapboxgl.Marker(element).setLngLat(this.spreadPosition(index)).addTo(this.map)
    })
  }

  // Where the n° (index + 1) goes around the middle of the district, so that the covers never overlap:
  // n°1 in the middle, n°2-4 on a small circle (450 m), n°5-10 on a bigger one (900 m).
  // Always the same places: nothing moves when you zoom or move the map
  spreadPosition(index) {
    const { lat, lng } = this.currentArea
    if (index === 0) return [lng, lat]

    const ring = index <= 3 ? { km: 0.45, count: 3, first: 1, turn: 0 }
                            : { km: 0.9, count: 6, first: 4, turn: Math.PI / 6 }
    const angle = ring.turn - Math.PI / 2 + ((index - ring.first) / ring.count) * 2 * Math.PI
    const dLat = (ring.km / 111) * Math.sin(angle)
    const dLng = (ring.km / (111 * Math.cos(lat * Math.PI / 180))) * Math.cos(angle)
    return [lng + dLng, lat + dLat]
  }

  // The 10 songs are on the map only for a district, and only when we are close enough
  showSongs() {
    return Boolean(this.currentArea?.district) && this.map.getZoom() >= this.songsZoom
  }

  get songsZoom() {
    return 13
  }

  // Small cover (or artist photo) with its rank
  songMarker(song, rank) {
    const picture = song.cover_url || song.picture_url
    const element = document.createElement("div")
    element.className = "song-marker"
    element.innerHTML = `${picture ? `<img src="${picture}" alt="" draggable="false">` : '<span class="song-marker-empty"></span>'}
                         <span class="song-marker-rank">${rank}</span>`
    element.title = song.title ? `${song.title} · ${song.artist}` : song.name
    return element
  }

  // Top 10 → Top 20 → Top 50
  reloadArea() {
    this.loadArea(this.currentArea)
  }

  // Orange marker = the area shown in the panel
  highlightArea() {
    (this.areas || []).forEach((area) => area.element?.classList.toggle("is-selected", area === this.currentArea))
  }

  // Badge in the header: people who listened to music near me this week (number + hover text)
  updateListenersNearby(count) {
    const badge = document.getElementById("listeners-nearby")
    if (!badge) return

    badge.textContent = count
    const text = `${count} ${count === 1 ? "music listener" : "music listeners"} near you this week`
    badge.parentElement.title = text
    badge.parentElement.setAttribute("data-bs-original-title", text) // Bootstrap tooltip reads it from here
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
        '<li class="list-group-item text-muted">Nothing here yet with these filters. Try another area or period.</li>'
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

  // Click on an artist: switch to Songs, filtered on this artist (same area)
  selectArtist(artist) {
    this.modeTargets.find((input) => input.value === "songs").checked = true
    this.artistTarget.value = artist.name
    this.filter()
  }

  clearArtist() {
    this.artistTarget.value = ""
    this.filter()
  }

  // ---------- SONG PANEL ----------

  // Click on a song of the list
  selectSong(song, index) {
    this.openSong(song.id, { rank: index + 1 }) // 6b
  }

  // load the full song info from Rails and show it
  async openSong(id, { rank = null, fit = false } = {}) {
    this.selectedId = id

    const response = await fetch(`/around_me/songs/${id}?${this.songParams()}`, {
      headers: { Accept: "application/json" }
    })
    if (!response.ok) return this.backToList()

    const song = await response.json()
    if (this.selectedId !== id) return // another song was clicked meanwhile

    this.fillDetail(song, rank)
    this.listPanelTarget.classList.add("d-none")
    this.detailTarget.classList.remove("d-none")
    // the circles on the visible map, and the map moves so that the ones near me are in view
    // (then "moveend" draws the circles of the new view)
    this.showSpots(song.area_circles, false)
    // The map shows my city (where I am), not every place where the song is played (that could be other cities)
    this.map.flyTo({ center: this.myPosition(), zoom: 12 })

    history.replaceState(history.state, "", `/around_me?song_id=${id}`) // keep Turbo's state: the back button still works
  }

  // Sent with a song request: the period, the visible map (for "In this area") and my live position
  songParams() {
    const bounds = this.map.getBounds()
    const params = new URLSearchParams({
      period: this.periodTarget.value,
      north: bounds.getNorth(),
      south: bounds.getSouth(),
      east: bounds.getEast(),
      west: bounds.getWest()
    })
    this.addMyPosition(params)
    return params
  }

  // The map moved while a song is open: new "In this area" numbers and circles (nothing else changes)
  async refreshAreaCounts() {
    const id = this.selectedId
    const response = await fetch(`/around_me/songs/${id}?${this.songParams()}`, {
      headers: { Accept: "application/json" }
    })
    if (!response.ok || this.selectedId !== id) return // another song was opened meanwhile

    const song = await response.json()
    this.showAreaCounts(song.area)
    this.showSpots(song.area_circles, false)
  }

  showAreaCounts(area) {
    const field = (name) => this.detailTarget.querySelector(`[data-field="${name}"]`)
    field("area-plays").textContent = area.plays
    field("area-listeners").textContent = area.listeners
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


    this.showAreaCounts(song.area)
    const shown = song.nearby_shown

    // Near me: circles of people close to each other, or approximate circles, or a hint
    this.songSpots = song.spots
    this.songAreas = []
    const hint = field("nearby-hint")
    const showWhere = field("show-where")
    showWhere.classList.add("d-none")
    hint.classList.remove("d-none")

    if (song.nearby_spots.length > 0) {
      // at least 2 people close to each other: the circles say it all
      hint.classList.add("d-none")
    } else if (song.nearby_listeners >= 2) {
      // several people near me, but not close to each other: small circles at approximate places (~2 km)
      this.songAreas = song.nearby_approx_spots
      field("nearby-text").textContent = "Places are approximate."
    } else if (song.nearby_plays > 0) {
      // only 1 person: showing it would show where they are
      field("nearby-text").textContent = "Played by 1 person near you, not shown on the map for privacy."
    } else {
      field("nearby-text").textContent = "Not played near you."
      this.zoomSpots = song.wide_spots
      showWhere.textContent = "Show where →"
      showWhere.classList.toggle("d-none", this.zoomSpots.length === 0)
    }

    // People near me who are not in any circle (alone: hidden for privacy)
    const hidden = song.nearby_listeners - shown.people
    if (shown.people > 0 && hidden > 0) {
      field("nearby-text").textContent = `+${hidden} more ${hidden === 1 ? "listener" : "listeners"} within 10 km, not shown for privacy.`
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
      song.friends.forEach((friend) => {
        const link = document.createElement("a")
        link.href = `/users/${friend.id}`
        link.className = "badge rounded-pill bg-primary-subtle text-primary-emphasis text-decoration-none"
        link.textContent = `@${friend.username}`
        friends.appendChild(link)
      })
    }

    // Links
    Object.entries(song.listen_links).forEach(([service, url]) => {
      const button = field(service)
      if (button) button.href = url
    })
    const lastfm = field("lastfm")
    lastfm.classList.toggle("d-none", !song.lastfm_url)
    if (song.lastfm_url) lastfm.href = song.lastfm_url

    // "+" menu (playlist, post, BeMusic): tell the form which song to add
    const addForm = this.detailTarget.querySelector("[data-add-to-playlist]")
    if (addForm) {
      addForm.querySelector('[data-song-field="song_id"]').value = song.id
    }
  }

  // Circles where the song is played: translucent, with a real size on the map ("about here")
  showSpots(spots, fit) {
    this.removeMarkers()
    this.showAreas(spots, fit)
  }

  // Move the map so that these spots are all visible (not too close: maxZoom 14)
  fitToSpots(spots) {
    const bounds = new mapboxgl.LngLatBounds()
    spots.forEach((spot) => bounds.extend([spot.lng, spot.lat]))
    this.map.fitBounds(bounds, { padding: 60, maxZoom: 14 })
  }


  // "Show where": fly to the closest place where the song was played, close enough to see the circles
  showWhere() {
    const nearest = this.nearestSpot(this.myPosition())
    this.map.flyTo({ center: [nearest.lng, nearest.lat], zoom: 12 })
  }

  // The spot closest to a position ([lng, lat])
  nearestSpot([lng, lat]) {
    const distance = (spot) =>
      (spot.lat - lat) ** 2 + ((spot.lng - lng) * Math.cos(lat * Math.PI / 180)) ** 2
    return this.zoomSpots.reduce((best, spot) => (distance(spot) < distance(best) ? spot : best))
  }

  backToList() {
    this.selectedId = null
    this.detailTarget.classList.add("d-none")
    this.listPanelTarget.classList.remove("d-none")
    history.replaceState(history.state, "", "/around_me") // keep Turbo's state: the back button still works
    this.showAreaMarkers()
  }

  closeOnMapClick(event) {
    if (event.originalEvent.target.closest(".mapboxgl-marker")) return

    // Click on a circle: the song stays open (its number of plays shows on hover)
    const circle = this.map.getLayer("areas") && this.map.queryRenderedFeatures(event.point, { layers: ["areas"] })[0]
    if (circle) return
    this.closeDetail()
  }

  closeDetail() {
    if (this.selectedId) this.backToList()
  }

  // ---------- FILTERS ----------

  filter() {
    this.updateTitle()
    if (this.selectedId) this.backToList()
    this.loadAreas()
  }

  // "Top 10 artists · Ixelles · Rap · This week"
  updateTitle() {
    const parts = [this.mode === "artists" ? "Top artists" : "Top songs"]
    if (this.currentArea) parts.push(this.currentArea.name)
    if (this.genreTarget.value) parts.push(this.genreTarget.selectedOptions[0].text)
    if (this.artistTarget.value) parts.push(this.artistTarget.value)
    parts.push(this.periodTarget.selectedOptions[0].text)
    this.titleTarget.textContent = parts.join(" · ")
    this.clearArtistTarget.classList.toggle("d-none", !this.artistTarget.value)
  }

  // ---------- HELPERS ----------

  // remove every marker (top 10 badges or song spots) and the areas
  removeMarkers() {
    ;(this.songMarkers || []).forEach((marker) => marker.remove())
    this.songMarkers = []
    this.markers.forEach((marker) => marker.remove())
    this.markers = []
    this.showAreas([], false)
  }

  // ---------- AREAS ----------

  // Translucent circles with a real size on the map (they grow when you zoom in), covering the people
  showAreas(areas, fit) {
    const data = {
      type: "FeatureCollection",
      features: areas.map((area) => ({
        type: "Feature",
        properties: { plays: area.plays },
        geometry: { type: "Polygon", coordinates: [this.circlePoints(area)] }
      }))
    }

    const source = this.map.getSource("areas")
    if (source) {
      source.setData(data)
    } else if (areas.length > 0) {
      this.map.addSource("areas", { type: "geojson", data: data })
      this.map.addLayer({
        id: "areas",
        type: "fill",
        source: "areas",
        paint: { "fill-color": "#C4461F", "fill-opacity": 0.35 }
      })
    }

    if (fit && areas.length > 0) {
      const bounds = new mapboxgl.LngLatBounds()
      areas.forEach((area) => this.circlePoints(area).forEach((point) => bounds.extend(point)))
      this.map.fitBounds(bounds, { padding: 40 })
    }
  }

  // A circle = 64 points around the middle (1° of latitude ≈ 111 km)
  circlePoints(area) {
    const points = []
    for (let i = 0; i <= 64; i++) {
      const angle = (i / 64) * 2 * Math.PI
      const dLat = (area.radius_km / 111) * Math.sin(angle)
      const dLng = (area.radius_km / (111 * Math.cos(area.lat * Math.PI / 180))) * Math.cos(angle)
      points.push([area.lng + dLng, area.lat + dLat])
    }
    return points
  }
}
