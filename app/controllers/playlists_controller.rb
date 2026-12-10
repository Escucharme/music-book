class PlaylistsController < ApplicationController
  before_action :set_my_playlist, only: [:edit, :update, :destroy]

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

  def new
    @playlist = Playlist.new
    @song = Song.from_params(params)
  end

  def create
    @playlist = current_user.playlists.new(playlist_params)

    if @playlist.save
      song = Song.from_params(params)
      @playlist.playlist_songs.create(song: song, added_by: current_user) if song
      notice = song ? "Playlist created with \"#{song.title}\"!" : "Playlist created!"
      redirect_to playlist_path(@playlist), notice: notice
    else
      @song = Song.from_params(params)
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @playlist.update(playlist_params)
      redirect_to playlist_path(@playlist), notice: "Playlist updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @playlist.destroy
    redirect_to playlists_path, notice: "Playlist deleted.", status: :see_other
  end

  private

  # Only MY playlists can be edited or deleted
  def set_my_playlist
    @playlist = current_user.playlists.find(params[:id])
  end

  def playlist_params
    params.require(:playlist).permit(:name, :description, :mood, :is_public)
  end

  # Everything the page needs, for my playlists or someone else's
  def load_page
    @playlist_songs = @playlist ? @playlist.playlist_songs.includes(:song, :added_by) : []

    playlists = @owner == current_user ? @owner.playlists : @owner.playlists.visible
    @sidebar_playlists = playlists.includes(:playlist_songs)

    @is_friend = @owner != current_user && current_user.friends.exists?(@owner.id)
  end
end
