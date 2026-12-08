require "net/http"
require "json"

class LastfmClient
  BASE_URL = "https://ws.audioscrobbler.com/2.0/"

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

  def cover_from(track)
    image = Array.wrap(track["image"]).find { |img| img["size"] == "extralarge" }
    image&.dig("#text").presence
  end
end
