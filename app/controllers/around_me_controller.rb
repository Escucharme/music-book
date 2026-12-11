class AroundMeController < ApplicationController
  PERIODS = {
    "hour" => -> { 1.hour.ago },
    "today" => -> { Time.current.beginning_of_day },
    "week" => -> { 7.days.ago },
    "month" => -> { 30.days.ago }
  }.freeze

  def index
    respond_to do |format|
      format.html do
        @genres = available_genres
        @song_id = Song.where(id: params[:song_id]).pick(:id)
        @my_be_music = BeMusic.today.find_by(user: current_user)
        providers = current_user.connected_accounts.pluck(:provider)
        @open_in = providers.include?("lastfm") && !providers.include?("spotify") ? "lastfm" : "spotify"
      end
      format.json { render json: top_songs }
    end
  end

  def song
    song = Song.find(params[:id])
    listenings = Listening.with_location.shared.since(period_start).where(song: song)

    render json: {
      id: song.id,
      title: song.title,
      artist: song.artist_name,
      genre: song.genre,
      cover_url: song.cover_url,
      plays: listenings.count,
      listeners: listenings.distinct.count(:user_id),
      friends: friends_who_listened(listenings),
      spotify_url: spotify_search_url(song),
      lastfm_url: song.lastfm_link,
      spots: spots_for(listenings)
    }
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

  def friends_who_listened(listenings)
    friend_ids = current_user.friends.ids
    User.where(id: listenings.where(user_id: friend_ids).select("listenings.user_id"))
        .pluck(:username)
  end

  def spotify_search_url(song)
    query = ERB::Util.url_encode("#{song.title} #{song.artist_name}")
    "https://open.spotify.com/search/#{query}"
  end

  def spots_for(listenings)
    listenings
      .group("ROUND(listenings.latitude::numeric, 2)", "ROUND(listenings.longitude::numeric, 2)")
      .having("COUNT(DISTINCT listenings.user_id) >= 2")
      .count
      .map { |(lat, lng), plays| { lat: lat.to_f, lng: lng.to_f, plays: plays } }
  end

  def bounds
    keys = %i[north south east west]
    return unless keys.all? { |key| params[key].present? }

    keys.to_h { |key| [key, params[key].to_f] }
  end
end
