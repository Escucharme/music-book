require "net/http"
require "json"

# Talks to the public Deezer API (free, no API key)
class DeezerClient
  SEARCH_URL = "https://api.deezer.com/search"

  # Returns the album cover URL of a song, or nil if not found
  def self.cover_for(title, artist)
    track = search_track(%(artist:"#{artist}" track:"#{title}")) ||
            search_track("#{title} #{artist}")

    track&.dig("album", "cover_xl") || track&.dig("album", "cover_big")
  end

  def self.search_track(query)
    uri = URI(SEARCH_URL)
    uri.query = URI.encode_www_form(q: query, limit: 1)

    response = Net::HTTP.get_response(uri)
    return nil unless response.is_a?(Net::HTTPSuccess)

    JSON.parse(response.body)["data"]&.first
  rescue StandardError
    nil
  end
end
