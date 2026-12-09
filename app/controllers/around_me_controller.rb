class AroundMeController < ApplicationController
  def index
    respond_to do |format|
      format.html
      format.json { render json: top_songs }
    end
  end

  private

  def top_songs
    listenings = Listening.recent.with_location.shared
    listenings = listenings.within_bounds(bounds) if bounds

    Song.top_from(listenings).map do |song|
      {
        id: song.id,
        title: song.title,
        artist: song.artist_name,
        genre: song.genre,
        cover_url: song.cover_url,
        plays: song.plays_count,
        listeners: song.listeners_count,
        lat: song.lat.to_f,
        lng: song.lng.to_f
      }
    end
  end

  def bounds
    keys = %i[north south east west]
    return unless keys.all? { |key| params[key].present? }

    keys.to_h { |key| [key, params[key].to_f] }
  end
end
