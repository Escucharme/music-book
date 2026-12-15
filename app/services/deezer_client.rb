require "net/http"
require "json"

# Talks to the public Deezer API (free, no API key)
class DeezerClient
  BASE_URL = "https://api.deezer.com"

  # ---------- Songs ----------

  # Returns the album cover URL of a song, or nil if not found
  def self.cover_for(title, artist)
    track = search_track(%(artist:"#{artist}" track:"#{title}")) ||
            search_track("#{title} #{artist}")

    track&.dig("album", "cover_xl") || track&.dig("album", "cover_big")
  end

  def self.search_track(query)
    get_json("/search", q: query, limit: 1)&.dig("data", 0)
  end

  # ---------- Artists ----------

  # Returns { id:, name:, picture_url:, fans:, deezer_url: } or nil
  def self.artist(name)
    Rails.cache.fetch(["deezer_artist", name.downcase], expires_in: 12.hours, skip_nil: true) do
      artist = get_json("/search/artist", q: name, limit: 1)&.dig("data", 0)
      next nil unless artist

      {
        id: artist["id"],
        name: artist["name"],
        picture_url: artist["picture_xl"] || artist["picture_big"],
        fans: artist["nb_fan"],
        deezer_url: artist["link"]
      }
    end
  end

  # Returns the artist's most popular songs: [{ title:, artist:, cover_url: }, ...]
  def self.top_tracks(artist_id, limit: 10)
    Rails.cache.fetch(["deezer_top_tracks", artist_id, limit], expires_in: 12.hours) do
      tracks = get_json("/artist/#{artist_id}/top", limit: limit)&.dig("data")

      Array.wrap(tracks).map do |track|
        {
          title: track["title"],
          artist: track.dig("artist", "name"),
          cover_url: track.dig("album", "cover_xl") || track.dig("album", "cover_big")
        }
      end
    end
  end

  # Returns all releases of an artist: [{ id:, title:, cover_url:, year:, type: }, ...]
  # type is "album", "single", "ep" or "compile"
  def self.albums(artist_id)
    Rails.cache.fetch(["deezer_albums", artist_id], expires_in: 12.hours) do
      albums = get_json("/artist/#{artist_id}/albums", limit: 100)&.dig("data")

      Array.wrap(albums)
        .map do |album|
          {
            id: album["id"],
            title: album["title"],
            cover_url: album["cover_big"] || album["cover_medium"],
            year: album["release_date"].to_s.first(4),
            release_date: album["release_date"].to_s,
            type: album["record_type"]
          }
        end
        .uniq { |album| [album[:title].downcase, album[:type]] }
        .sort_by { |album| album[:release_date] }
        .reverse
    end
  end

  # Top albums of the Deezer chart, with their release date
  # [{ deezer_id:, title:, artist_name:, cover_url:, record_type:, released_on: }, ...]
  def self.chart_releases(limit: 100)
    chart = Array.wrap(get_json("/chart/0/albums", limit: limit)&.dig("data"))
    dates = in_parallel(chart) { |album| album_date(album["id"]) }

    chart.zip(dates).filter_map do |album, date|
      next unless date

      {
        deezer_id: album["id"],
        title: album["title"],
        artist_name: album.dig("artist", "name"),
        cover_url: album["cover_big"] || album["cover_medium"],
        record_type: album["record_type"] || "album",
        released_on: date
      }
    end
  end

  # Release date of an album (kept 7 days: it never changes)
  def self.album_date(album_id)
    Rails.cache.fetch(["deezer_album_date", album_id], expires_in: 7.days, skip_nil: true) do
      text = get_json("/album/#{album_id}")&.dig("release_date")
      Date.parse(text.to_s) rescue nil
    end
  end

  # Runs the block on each item, 8 at a time (Deezer calls in parallel instead of one by one)
  def self.in_parallel(items, threads: 8)
    items.each_slice(threads).flat_map do |slice|
      slice.map { |item| Thread.new { yield item } }.map(&:value)
    end
  end

  # Returns an album with its songs: { title:, cover_url:, year:, tracks: [{ title:, artist: }, ...] }
  def self.album(album_id)
    Rails.cache.fetch(["deezer_album", album_id], expires_in: 12.hours, skip_nil: true) do
      album = get_json("/album/#{album_id}")
      next nil if album.nil? || album["error"]

      tracks = get_json("/album/#{album_id}/tracks", limit: 100)&.dig("data")

      {
        title: album["title"],
        cover_url: album["cover_big"],
        year: album["release_date"].to_s.first(4),
        tracks: Array.wrap(tracks).map { |track| { title: track["title"], artist: track.dig("artist", "name") } }
      }
    end
  end

  # ---------- Helper ----------

  # Calls the Deezer API and returns the parsed JSON, or nil if something goes wrong
  def self.get_json(path, params = {})
    uri = URI("#{BASE_URL}#{path}")
    uri.query = URI.encode_www_form(params)

    response = Net::HTTP.get_response(uri)
    return nil unless response.is_a?(Net::HTTPSuccess)

    JSON.parse(response.body)
  rescue StandardError
    nil
  end
end
