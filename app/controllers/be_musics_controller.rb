class BeMusicsController < ApplicationController
  def create
    song = Song.from_params(params[:be_music] || params)

    if song.nil?
      redirect_back fallback_location: posts_path, alert: "Song not found.", status: :see_other
      return
    end

    @be_music = current_user.be_musics.new(song: song)

    if @be_music.save
      redirect_back fallback_location: posts_path,
                    notice: "\"#{song.title}\" is your BeMusic of the day!", status: :see_other
    else
      redirect_back fallback_location: posts_path,
                    alert: "You already posted your BeMusic today.", status: :see_other
    end
  end
end
