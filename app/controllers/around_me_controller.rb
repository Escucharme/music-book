class AroundMeController < ApplicationController
  PERIODS = {
    "hour"  => -> { 1.hour.ago },
    "today" => -> { Time.current.beginning_of_day },
    "week"  => -> { 7.days.ago },
    "month" => -> { 30.days.ago }
  }.freeze

  def index
    respond_to do |format|
      format.html { @genres = available_genres }
      format.json { render json: top_songs }
    end
  end

  private

  def top_songs
    listenings = Listening.with_location.shared.since(period_start)
    listenings = listenings.within_bounds(bounds) if bounds

    songs = Song.all
    songs = songs.where(genre: params[:genre]) if params[:genre].present?

    songs.top_from(listenings).map do |song|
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

  def period_start
    (PERIODS[params[:period]] || PERIODS["week"]).call
  end

  def available_genres
    Song.where.not(genre: [nil, ""]).distinct.order(:genre).pluck(:genre)
  end

  def bounds
    keys = %i[north south east west]
    return unless keys.all? { |key| params[key].present? }

    keys.to_h { |key| [key, params[key].to_f] }
  end
end
