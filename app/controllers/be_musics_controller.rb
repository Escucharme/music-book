class BeMusicsController < ApplicationController
  def create
    @be_music = BeMusic.new(be_music_params)
    @be_music.user = current_user

    if @be_music.save
      redirect_back fallback_location: posts_path,
                    notice: "\"#{@be_music.song.title}\" is your BeMusic of the day!", status: :see_other
    else
      redirect_back fallback_location: posts_path,
                    alert: "You already posted your BeMusic today.", status: :see_other
    end
  end

  private

  def be_music_params
    params.require(:be_music).permit(:song_id)
  end
end
