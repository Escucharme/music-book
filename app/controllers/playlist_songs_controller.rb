class PlaylistSongsController < ApplicationController
  before_action :set_my_playlist
  def create
    song = Song.from_params(params)
    return finish(alert: "Song not found.") if song.nil?

    @playlist_song = @playlist.playlist_songs.new(song: song, added_by: current_user)

    if @playlist_song.save
      finish(notice: "\"#{song.title}\" added to #{@playlist.name}.")
    else
      @playlist_song = nil
      finish(alert: "\"#{song.title}\" is already in #{@playlist.name}.")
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

  # From the AI suggestions (params[:stream]): update the page with Turbo Streams (create.turbo_stream.erb).
  # Everywhere else: back to the previous page, like before
  def finish(message)
    if params[:stream].present?
      message.each { |type, text| flash.now[type] = text }
      render :create, formats: :turbo_stream
    else
      redirect_back fallback_location: playlist_path(@playlist), **message, status: :see_other
    end
  end

  # Only MY playlists can be changed
  def set_my_playlist
    @playlist = current_user.playlists.find(params[:playlist_id])
  end
end
