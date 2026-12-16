class SearchesController < ApplicationController
  # People (the songs and artists come from #lastfm, loaded right after)
  def index
    if params[:query].present?
      query = "%#{params[:query]}%"
      @search_users = songs_only? || !wants?("friends") ? [] : User.where("username ILIKE ?", query).limit(5)
    end
    render layout: false
  end

  # Artists (with their Deezer photo) and songs (ours first, then the Last.fm ones we don't have yet)
  def lastfm
    query = "%#{params[:query]}%"
    lastfm_tracks = LastfmClient.search(params[:query])
    db_songs = Song.where("title ILIKE ? OR artist_name ILIKE ?", query, query).limit(5)

    if wants?("songs")
      @search_songs = db_songs
      extra = lastfm_tracks.reject do |track|
        db_songs.any? { |song| song.title == track[:title] && song.artist_name == track[:artist] }
      end
      covers = DeezerClient.in_parallel(extra) { |track| cover_for(track) }
      @search_lastfm = extra.zip(covers).map { |track, cover| track.merge(cover_url: cover) }
    else
      @search_songs = []
      @search_lastfm = []
    end

    if songs_only? || !wants?("artists")
      @search_artists = []
    else
      db_artists = Song.where("artist_name ILIKE ?", query).distinct.limit(5).pluck(:artist_name)
      track_artists = lastfm_tracks.map { |track| track[:artist].to_s }
      track_artists = track_artists.select { |artist| artist.downcase.include?(params[:query].downcase) }
      names = (db_artists + track_artists + LastfmClient.search_artists(params[:query])).uniq(&:downcase).first(5)
      deezer = DeezerClient.in_parallel(names) { |name| DeezerClient.artist(name) }
      @search_artists = names.zip(deezer).map { |name, artist| { name: name, picture_url: artist&.dig(:picture_url) } }
    end

    render layout: false
  end

  private

  def songs_only?
    ["post", "be_music"].include?(params[:mode])
  end

  # Deezer cover of a Last.fm song (kept 7 days)
  def cover_for(track)
    Rails.cache.fetch(["search_cover", track[:title], track[:artist]], expires_in: 7.days, skip_nil: true) do
      DeezerClient.cover_for(track[:title], track[:artist])
    end
  end

  # Filter chosen in the search pop-up: "all" (default), "friends", "artists" or "songs"
  def wants?(type)
    filter = params[:type].presence || "all"
    filter == "all" || filter == type
  end
end
