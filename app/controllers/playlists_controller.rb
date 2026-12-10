class PlaylistsController < ApplicationController
  def index
    @owner = current_user
    @playlist = current_user.playlists.first
    load_page
    render :show
  end

  def show
    @playlist = Playlist.find(params[:id])

    unless @playlist.is_public? || @playlist.owned_by?(current_user)
      redirect_to playlists_path, alert: "This playlist is private."
      return
    end

    @owner = @playlist.user
    load_page
  end

  private

  # Everything the page needs, for my playlists or someone else's
  def load_page
    @playlist_songs = @playlist ? @playlist.playlist_songs.includes(:song, :added_by) : []

    playlists = @owner == current_user ? @owner.playlists : @owner.playlists.visible
    @sidebar_playlists = playlists.includes(:playlist_songs)

    @is_friend = @owner != current_user && current_user.friends.exists?(@owner.id)
  end
end
