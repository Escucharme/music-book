class PlaylistSongsController < ApplicationController
  before_action :set_my_playlist
  def create
    song = Song.from_params(params)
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
end
