require "net/http"
require "json"

class LastfmClient
  BASE_URL = "https://ws.audioscrobbler.com/2.0/"
  PLACEHOLDER_IMAGE = "2a96cbd8b46e442fc41c2b86b821562f"

  def self.search(query)
    uri = URI(BASE_URL)
    uri.query = URI.encode_www_form(
      method: "track.search",
      track: query,
      api_key: ENV.fetch("LASTFM_API_KEY"),
      format: "json",
      limit: 5
    )
    response = Net::HTTP.get_response(uri)
    return [] unless response.is_a?(Net::HTTPSuccess)

    tracks = Array.wrap(JSON.parse(response.body).dig("results", "trackmatches", "track"))
    tracks.map { |track| { title: track["name"], artist: track["artist"] } }
  rescue StandardError
    []
  end

  def self.search_artists(query)
    uri = URI(BASE_URL)
    uri.query = URI.encode_www_form(
      method: "artist.search",
      artist: query,
      api_key: ENV.fetch("LASTFM_API_KEY"),
      format: "json",
      limit: 10
    )
    response = Net::HTTP.get_response(uri)
    return [] unless response.is_a?(Net::HTTPSuccess)

    artists = Array.wrap(JSON.parse(response.body).dig("results", "artistmatches", "artist"))
    popular = artists.select { |artist| artist["listeners"].to_i >= 5_000 }
    names = popular.map { |artist| artist["name"] }
    names.reject { |name| name.match?(/feat\.|ft\./i) }
  rescue StandardError
    []
  end

  def initialize(username)
    @username = username
  end

  def current_track
    track = recent_tracks.first
    return nil unless track

    {
      title: track["name"],
      artist: track.dig("artist", "#text"),
      cover_url: cover_from(track),
      playing: track.dig("@attr", "nowplaying") == "true"
    }
  end

  private

  def recent_tracks
    uri = URI(BASE_URL)
    uri.query = URI.encode_www_form(
      method: "user.getrecenttracks",
      user: @username,
      api_key: ENV.fetch("LASTFM_API_KEY"),
      format: "json",
      limit: 1
    )
    response = Net::HTTP.get_response(uri)
    return [] unless response.is_a?(Net::HTTPSuccess)

    Array.wrap(JSON.parse(response.body).dig("recenttracks", "track"))
  rescue StandardError
    []
  end

  # Grey star from last fm
  def cover_from(track)
    image = Array.wrap(track["image"]).find { |img| img["size"] == "extralarge" }
    url = image&.dig("#text").presence
    return nil if url.nil? || url.include?(PLACEHOLDER_IMAGE)

    url
  end
end
