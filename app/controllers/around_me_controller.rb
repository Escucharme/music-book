class AroundMeController < ApplicationController
  PERIODS = {
    "hour" => -> { 1.hour.ago },
    "today" => -> { Time.current.beginning_of_day },
    "week" => -> { 7.days.ago },
    "month" => -> { 30.days.ago }
  }.freeze

  # Size of every circle on the map (in km). Circles mean "about here", never an exact place
  CIRCLE_RADIUS_KM = 0.2

  def index
    respond_to do |format|
      format.html do
        @genres = available_genres
        @artist = params[:artist].presence # coming from "See on the map" on an artist page
        @song_id = Song.where(id: params[:song_id]).pick(:id) || song_from_title&.id
        @listeners_nearby = listeners_nearby
      end
      format.json do
        render json: { areas: areas, listeners_nearby: listeners_nearby }
      end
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
      area: area_counts(listenings),
      area_circles: area_circles(listenings),
      friends: friends_who_listened(listenings),
      listen_links: song.listen_links,
      lastfm_url: song.lastfm_link,
      spots: spots_for(listenings),
      wide_spots: wide_spots_for(listenings),
      nearby_plays: nearby.count,
      nearby_listeners: nearby.distinct.count(:user_id),
      nearby_spots: spots_for(nearby),
      nearby_approx_spots: approx_spots_for(nearby),
      nearby_shown: shown_near_me(nearby)
    }
  end

  # Top 10 / 20 / 50 of one area (a district, or a whole city), when you click it on the map
  def area
    listenings = filtered_listenings.where(city: params[:city])
    listenings = listenings.where(district: params[:district]) if params[:district].present?
    limit = [10, 20, 50].include?(params[:limit].to_i) ? params[:limit].to_i : 10

    render json: {
      name: params[:district].presence || params[:city],
      listeners: listenings.distinct.count(:user_id),
      items: params[:mode] == "artists" ? area_artists(listenings, limit) : area_songs(listenings, limit)
    }
  end

  private

  # A song clicked on an artist page that is not on MusicBook yet: we add it (like a search does).
  # "song_artist" and not "artist": "artist" is already the artist filter of the map
  def song_from_title
    return if params[:title].blank? || params[:song_artist].blank?

    Song.where("LOWER(title) = ? AND LOWER(artist_name) = ?", params[:title].downcase, params[:song_artist].downcase).first ||
      Song.create(title: params[:title], artist_name: params[:song_artist], cover_url: params[:cover_url].presence)
  end

  # Listenings with a position, in the period, with the genre / artist filters
  def filtered_listenings
    listenings = Listening.with_location.since(period_start).joins(:song)
    listenings = listenings.where(songs: { genre: params[:genre] }) if params[:genre].present?
    listenings = listenings.merge(Song.by_artist(params[:artist])) if params[:artist].present?
    listenings
  end

  # One area per district (zoomed in) or per city (zoomed out), with its n°1.
  # Its position is the middle of ALL its listenings (not only the visible ones): it never moves
  def areas
    by_city = params[:level] == "city"
    keys = by_city ? ["listenings.city"] : ["listenings.city", "listenings.district"]
    listenings = filtered_listenings.where.not(city: nil)
    tops = top_by_area(listenings, keys)

    listenings.group(*keys)
              .pluck(*keys, Arel.sql("AVG(listenings.latitude)"), Arel.sql("AVG(listenings.longitude)"),
                     Arel.sql("COUNT(DISTINCT listenings.user_id)"))
              .filter_map do |*names, lat, lng, listeners|
                next unless tops[names] # no n°1 (privacy: 2 listeners minimum)

                { city: names.first, district: (names.last unless by_city), name: names.last,
                  lat: lat.to_f, lng: lng.to_f, listeners: listeners, top: tops[names] }
              end
  end

  # The n°1 (song or artist) of every area: { ["Brussels-Capital", "Ixelles"] => { title:, … } }
  def top_by_area(listenings, keys)
    item = params[:mode] == "artists" ? "songs.artist_name" : "songs.id"
    rows = listenings.group(*keys, item)
                     .having("COUNT(DISTINCT listenings.user_id) >= 2")
                     .pluck(*keys, item, Arel.sql("COUNT(DISTINCT listenings.user_id)"), Arel.sql("COUNT(*)"))

    # For every area, keep the row with the most listeners (then the most plays)
    best = rows.group_by { |row| row.first(keys.size) }
               .transform_values { |group| group.max_by { |row| row.last(2) }[keys.size] }

    if params[:mode] == "artists"
      pictures = DeezerClient.in_parallel(best.values.uniq) { |name| DeezerClient.artist(name)&.dig(:picture_url) }
      pictures = best.values.uniq.zip(pictures).to_h
      best.transform_values { |name| { name: name, picture_url: pictures[name] } }
    else
      songs = Song.where(id: best.values).index_by(&:id)
      best.transform_values { |id| song_json(songs[id]) }
    end
  end

  # Top songs of an area (2 listeners minimum, like everywhere on the map)
  def area_songs(listenings, limit)
    rows = listenings.group("songs.id")
                     .having("COUNT(DISTINCT listenings.user_id) >= 2")
                     .order(Arel.sql("COUNT(DISTINCT listenings.user_id) DESC, COUNT(*) DESC"))
                     .limit(limit)
                     .pluck("songs.id", Arel.sql("COUNT(DISTINCT listenings.user_id)"), Arel.sql("COUNT(*)"),
                            Arel.sql("AVG(listenings.latitude)"), Arel.sql("AVG(listenings.longitude)"))
    songs = Song.where(id: rows.map(&:first)).index_by(&:id)
    rows.map do |id, listeners, plays, lat, lng|
      song_json(songs[id]).merge(listeners: listeners, plays: plays, lat: lat.to_f, lng: lng.to_f)
    end
  end

  # Top artists of an area (same rule; songs "A feat. B" are left out, like before)
  def area_artists(listenings, limit)
    rows = listenings.where("songs.artist_name !~* ?", Song::COLLAB_PATTERN)
                     .group("songs.artist_name")
                     .having("COUNT(DISTINCT listenings.user_id) >= 2")
                     .order(Arel.sql("COUNT(DISTINCT listenings.user_id) DESC, COUNT(*) DESC"))
                     .limit(limit)
                     .pluck("songs.artist_name", Arel.sql("COUNT(DISTINCT listenings.user_id)"), Arel.sql("COUNT(*)"),
                            Arel.sql("AVG(listenings.latitude)"), Arel.sql("AVG(listenings.longitude)"))
    pictures = DeezerClient.in_parallel(rows.map(&:first)) { |name| DeezerClient.artist(name)&.dig(:picture_url) }
    rows.zip(pictures).map do |(name, listeners, plays, lat, lng), picture|
      { name: name, picture_url: picture, listeners: listeners, plays: plays, lat: lat.to_f, lng: lng.to_f }
    end
  end

  def song_json(song)
    { id: song.id, title: song.title, artist: song.artist_name, genre: song.genre, cover_url: song.cover_url }
  end

  # Where I am for Around Me: my real position if I share my live location and the browser sent it,
  # otherwise the neighbourhood of my profile (same rule as when a listening is saved)
  def my_position
    if current_user.location_sharing && params[:lat].present? && params[:lng].present?
      [params[:lat].to_f, params[:lng].to_f]
    else
      [current_user.latitude, current_user.longitude]
    end
  end

  # The listenings of a song about 10 km around me (none if I have no position at all)
  def nearby_listenings(listenings)
    lat, lng = my_position
    return listenings.none if lat.blank? || lng.blank?

    listenings.around(lat, lng)
  end

  # People who listened to music near me this week (about 10 km around)
  def listeners_nearby
    lat, lng = my_position
    Listening.with_location.recent.around(lat || 50.8503, lng || 4.3517).distinct.count(:user_id)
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

  # My friends who played the song: id (for the link to their profile) + username
  def friends_who_listened(listenings)
    friend_ids = current_user.friends.ids
    User.where(id: listenings.where(user_id: friend_ids).select("listenings.user_id"))
        .pluck(:id, :username)
        .map { |id, username| { id: id, username: username } }
  end

  # Exact spots: places where at least 2 different people played the song close to each other (privacy).
  # We look from the people, not with a fixed grid: people less than radius_km apart form a group.
  # The spot is the middle of the group, never where one person is.
  def spots_for(listenings, radius_km: 1)
    groups = group_close_points(points_for(listenings), radius_km)

    groups.select { |group| group.map(&:first).uniq.size >= 2 }
          .map { |group| spot(group) }
  end

  # A circle in the middle of a group
  def spot(group)
    { lat: average(group, 1), lng: average(group, 2), plays: group.size, radius_km: CIRCLE_RADIUS_KM }
  end

  # Bigger spots (about a city) for "Show where" / "Show area": same rule with 10 km
  def wide_spots_for(listenings)
    spots_for(listenings, radius_km: 10)
  end

  # Approximate places (about 2 km): every listening goes to the middle of its 2-km square,
  # so a small circle never shows exactly where someone listened.
  # Only if at least 2 different people (privacy: one person alone is never shown)
  def approx_spots_for(listenings)
    points = points_for(listenings)
    return [] if points.map(&:first).uniq.size < 2

    points.group_by { |_user_id, lat, lng| [(lat / 0.02).round * 0.02, (lng / 0.02).round * 0.02] }
          .map do |(lat, lng), group|
            { lat: lat.round(4), lng: lng.round(4), plays: group.size, radius_km: CIRCLE_RADIUS_KM }
          end
  end

  # Circles on the visible map, same privacy rules as near me: groups of at least 2 people
  # less than 1 km apart, or (if there is none) approximate places when at least 2 people are on the map.
  # One person alone on the map is never shown

  def area_circles(listenings)
    return [] unless bounds

    visible = listenings.within_bounds(bounds)
    groups = spots_for(listenings).select { |spot| in_bounds?(spot) }
    groups.any? ? groups : approx_spots_for(visible)
  end

  # Is the middle of a circle on the visible map?
  def in_bounds?(spot)
    spot[:lat].between?(bounds[:south], bounds[:north]) &&
      spot[:lng].between?(bounds[:west], bounds[:east])
  end

  # Plays and listeners on the visible map (sent by the map as north/south/east/west)
  def area_counts(listenings)
    visible = bounds ? listenings.within_bounds(bounds) : listenings.none
    { plays: visible.count, listeners: visible.distinct.count(:user_id) }
  end

  # People and plays in the circles near me (only what is shown on the map)
  def shown_near_me(listenings)
    points = points_for(listenings)
    groups = group_close_points(points, 1).select { |group| group.map(&:first).uniq.size >= 2 }
    # no group of 2 close people, but at least 2 people around: the approximate circles show everyone
    groups = [points] if groups.empty? && points.map(&:first).uniq.size >= 2

    shown = groups.flatten(1)
    { people: shown.map(&:first).uniq.size, plays: shown.size }
  end

  # [[user_id, lat, lng], …]
  def points_for(listenings)
    listenings.pluck(:user_id, :latitude, :longitude)
  end

  # Every point joins the groups it is close to (and merges them). A point close to nobody stays alone
  def group_close_points(points, radius_km)
    groups = []
    points.each do |point|
      close, others = groups.partition do |group|
        group.any? { |other| distance_km(point, other) <= radius_km }
      end
      groups = others + [close.flatten(1) + [point]]
    end
    groups
  end

  # Distance between 2 points in km (1° of latitude ≈ 111 km, longitude degrees are shorter up north)
  def distance_km(point, other)
    d_lat = (other[1] - point[1]) * 111
    d_lng = (other[2] - point[2]) * 111 * Math.cos(point[1] * Math::PI / 180)
    Math.sqrt((d_lat**2) + (d_lng**2))
  end

  # Average latitude (index 1) or longitude (index 2) of a group of points
  def average(group, index)
    group.sum { |point| point[index] } / group.size
  end

  def bounds
    keys = %i[north south east west]
    return unless keys.all? { |key| params[key].present? }

    keys.to_h { |key| [key, params[key].to_f] }
  end
end
