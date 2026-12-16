class SearchesController < ApplicationController
  def index
    if params[:query].present?
      query = "%#{params[:query]}%"
      @search_songs = wants?("songs") ? Song.where("title ILIKE ? OR artist_name ILIKE ?", query, query).limit(5) : []
      @search_users = songs_only? || !wants?("friends") ? [] : User.where("username ILIKE ?", query).limit(5)
    end
    render layout: false
  end

  def lastfm
    query = "%#{params[:query]}%"
    lastfm_tracks = LastfmClient.search(params[:query])

    db_songs = Song.where("title ILIKE ? OR artist_name ILIKE ?", query, query).limit(5)
    @search_lastfm = lastfm_tracks.reject do |track|
      db_songs.any? { |song| song.title == track[:title] && song.artist_name == track[:artist] }
    end

    if songs_only?
      @search_artists = []
    else
      db_artists = Song.where("artist_name ILIKE ?", query).distinct.limit(5).pluck(:artist_name)
      track_artists = lastfm_tracks.map { |track| track[:artist].to_s }
      track_artists = track_artists.select { |artist| artist.downcase.include?(params[:query].downcase) }
      @search_artists = (db_artists + track_artists + LastfmClient.search_artists(params[:query])).uniq(&:downcase).first(5)
    end
    # Filters: no Last.fm songs when looking for artists only, no artists when looking for songs only
    @search_lastfm = [] unless wants?("songs")
    @search_artists = [] unless wants?("artists")
    render layout: false
  end

  private

  def songs_only?
    ["post", "be_music"].include?(params[:mode])
  end

  # Filter chosen in the navbar search: "all" (default), "friends", "artists" or "songs"
  def wants?(type)
    filter = params[:type].presence || "all"
    filter == "all" || filter == type
  end
end
