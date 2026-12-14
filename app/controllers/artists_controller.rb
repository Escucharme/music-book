class ArtistsController < ApplicationController
  def index
  end

  def show
    @artist = DeezerClient.artist(params[:name])
    @name = @artist ? @artist[:name] : params[:name]
    @top_tracks = @artist ? DeezerClient.top_tracks(@artist[:id]) : []
    albums = @artist ? DeezerClient.albums(@artist[:id]) : []
    @albums = albums.select { |album| %w[album compile].include?(album[:type]) }
    @singles = albums.select { |album| %w[single ep].include?(album[:type]) }

    # Songs of this artist on MusicBook (to link titles to Around Me)
    @songs_on_musicbook = artist_songs.index_by { |song| song.title.downcase }

    # Listenings of this artist on MusicBook, this week
    listenings = Listening.recent.where(song: artist_songs)
    @plays = listenings.count
    @listeners = listenings.distinct.count(:user_id)
    @friends = User.where(id: listenings.where(user_id: current_user.friends.ids).select(:user_id))
  end

  def album
    @name = params[:name]
    @album = DeezerClient.album(params[:album_id])
    @songs_on_musicbook = artist_songs.index_by { |song| song.title.downcase }
    render layout: false
  end

  private

  def artist_songs
    @artist_songs ||= Song.where("artist_name ILIKE ?", "%#{Song.sanitize_sql_like(@name)}%")
  end
end
