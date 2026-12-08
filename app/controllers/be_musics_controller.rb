class BeMusicsController < ApplicationController
  def create
    @be_music = BeMusic.new(be_music_params)
    @be_music.user = current_user
    if @be_music.save
      redirect_to posts_path, notice: "Dein Be-Music für heute ist gepostet!"
    else
      redirect_to posts_path, alert: "Du hast heute schon einen Be-Music gepostet."
    end
  end

  private

  def be_music_params
    params.require(:be_music).permit(:song_id)
  end
end
