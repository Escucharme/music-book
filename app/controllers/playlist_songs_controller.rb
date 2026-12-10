class PlaylistSongsController < ApplicationController
  before_action :set_my_playlist
  def create
    song = find_or_create_song
    if song.nil?
      redirect_back fallback_location: playlist_path(@playlist),
                    alert: "Song not found.", status: :see_other
      return
    end

    playlist_song = @playlist.playlist_songs.new(song: song, added_by: current_user)

    if playlist_song.save
      message = "\"#{song.title}\" added to #{@playlist.name}."
      redirect_back fallback_location: playlist_path(@playlist), notice: message, status: :see_other
    else
      message = "\"#{song.title}\" is already in #{@playlist.name}."
      redirect_back fallback_location: playlist_path(@playlist), alert: message, status: :see_other
    end
  end

  # DELETE /playlists/:playlist_id/playlist_songs/:id
  def destroy
    playlist_song = @playlist.playlist_songs.find(params[:id])
    playlist_song.destroy
    redirect_to playlist_path(@playlist),
                notice: "\"#{playlist_song.song.title}\" removed.", status: :see_other
  end

  private

  # Only MY playlists can be changed
  def set_my_playlist
    @playlist = current_user.playlists.find(params[:playlist_id])
  end

  def find_or_create_song
    if params[:song_id].present?
      Song.find_by(id: params[:song_id])
    elsif params[:title].present? && params[:artist].present?
      song = Song.find_or_create_by(title: params[:title].strip, artist_name: params[:artist].strip)
      song.update(cover_url: params[:cover_url]) if song.cover_url.blank? && params[:cover_url].present?
      song.update(lastfm_url: params[:lastfm_url]) if song.lastfm_url.blank? && params[:lastfm_url].present?
      song.persisted? ? song : nil
    end
  end
end
