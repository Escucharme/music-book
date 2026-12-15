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
        @artist = params[:artist].presence # coming from "See on the map" on an artist page
        @song_id = Song.where(id: params[:song_id]).pick(:id)
        @listeners_nearby = listeners_nearby
      end
      format.json { render json: params[:mode] == "artists" ? top_artists : top_songs }
    end
  end

  def song
    song = Song.find(params[:id])
    listenings = Listening.with_location.since(period_start).where(song: song)
    nearby = nearby_listenings(listenings)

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
      spots: spots_for(listenings),
      wide_spots: wide_spots_for(listenings),
      nearby_plays: nearby.count,
      nearby_spots: spots_for(nearby).any?,
      nearby_wide_spots: wide_spots_for(nearby)
    }
  end

  private

   # The listenings of a song about 10 km around me (none if I have no neighbourhood in my profile)
  def nearby_listenings(listenings)
    return listenings.none if current_user.latitude.blank? || current_user.longitude.blank?

    listenings.around(current_user.latitude, current_user.longitude)
  end

  # People who listened to music near me this week (about 10 km around)
  def listeners_nearby
    lat = current_user.latitude || 50.8503
    lng = current_user.longitude || 4.3517
    Listening.with_location.recent.around(lat, lng).distinct.count(:user_id)
  end

  # Listenings shown on the map: with a position, in the period, in the visible area
  def map_listenings
    listenings = Listening.with_location.since(period_start)
    bounds ? listenings.within_bounds(bounds) : listenings
  end

  def top_songs
    listenings = map_listenings

    songs = Song.all
    songs = songs.where(genre: params[:genre]) if params[:genre].present?
    songs = songs.by_artist(params[:artist]) if params[:artist].present?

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

  # Top 10 artists in the area: same privacy rule as songs (at least 2 listeners)
  def top_artists
    listenings = map_listenings.joins(:song).where("songs.artist_name !~* ?", Song::COLLAB_PATTERN)
    listenings = listenings.where(songs: { genre: params[:genre] }) if params[:genre].present?

    listenings.group("songs.artist_name")
              .having("COUNT(DISTINCT listenings.user_id) >= 2")
              .order(Arel.sql("COUNT(DISTINCT listenings.user_id) DESC, COUNT(*) DESC"))
              .limit(10)
              .pluck("songs.artist_name", Arel.sql("COUNT(*)"), Arel.sql("COUNT(DISTINCT listenings.user_id)"),
                     Arel.sql("AVG(listenings.latitude)"), Arel.sql("AVG(listenings.longitude)"))
              .map do |name, plays, listeners, lat, lng|
                {
                  name: name,
                  picture_url: DeezerClient.artist(name)&.dig(:picture_url),
                  plays: plays,
                  listeners: listeners,
                  lat: lat.to_f,
                  lng: lng.to_f
                }
              end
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

   # Bigger spots (about 10 km, so about a city) for "Show where" / "Show area":
  # same privacy rule (at least 2 listeners), the circle sits where people really listened
  def wide_spots_for(listenings)
    listenings
      .group("ROUND(listenings.latitude::numeric, 1)", "ROUND(listenings.longitude::numeric, 1)")
      .having("COUNT(DISTINCT listenings.user_id) >= 2")
      .pluck(Arel.sql("AVG(listenings.latitude)"), Arel.sql("AVG(listenings.longitude)"), Arel.sql("COUNT(*)"))
      .map { |lat, lng, plays| { lat: lat.to_f, lng: lng.to_f, plays: plays } }
  end

  def bounds
    keys = %i[north south east west]
    return unless keys.all? { |key| params[key].present? }

    keys.to_h { |key| [key, params[key].to_f] }
  end
end
