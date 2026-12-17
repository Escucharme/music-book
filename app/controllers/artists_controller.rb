class ArtistsController < ApplicationController
  def index
    @trending = top_artists(Listening.recent)
    @friends_top = top_artists(Listening.recent.where(user_id: current_user.friends.ids))
    @my_top = top_artists(current_user.listenings.where("played_at >= ?", 30.days.ago))
    @new_releases = NewRelease.ordered
    refresh_new_releases_once_a_day

    # Artist photos: load them all at once (in parallel) instead of one by one in the view
    names = (@trending + @friends_top + @my_top).map(&:first).uniq
    DeezerClient.in_parallel(names) { |name| DeezerClient.artist(name) }

    # The #1 artist of every tab (Trending, Friends, You), shown in big with their most popular song
    @heroes = { "trending" => @trending, "friends" => @friends_top, "you" => @my_top }
              .transform_values { |list| hero_for(list.first&.first) }
  end

  def show
    @artist = DeezerClient.artist(params[:name])
    @name = @artist ? @artist[:name] : params[:name]
    @top_tracks = @artist ? DeezerClient.top_tracks(@artist[:id]) : []
    albums = @artist ? DeezerClient.albums(@artist[:id]) : []
    @albums = albums.select { |album| %w[album compile].include?(album[:type]) }
    @singles = albums.select { |album| %w[single ep].include?(album[:type]) }

    # Songs of this artist on MusicBook (to link titles to Around Me)
    @songs_on_musicbook = artist_songs.index_by { |song| song.title.downcase }

    # Listenings of this artist on MusicBook, this week
    listenings = Listening.recent.where(song: artist_songs)
    @plays = listenings.count
    @listeners = listenings.distinct.count(:user_id)
    @friends = User.where(id: listenings.where(user_id: current_user.friends.ids).select(:user_id))
  end

  def album
    @name = params[:name]
    @album = DeezerClient.album(params[:album_id])
    @songs_on_musicbook = artist_songs.index_by { |song| song.title.downcase }
    render layout: false
  end

  private

  def artist_songs
    @artist_songs ||= Song.by_artist(@name)
  end

  # The most played artists in these listenings: [["Stromae", 212], ["Angèle", 180], ...]
  # { artist: {name, picture_url…}, song: {title, artist…} } of an artist (nil if Deezer doesn't know them)
  def hero_for(name)
    artist = name && DeezerClient.artist(name)
    return unless artist

    { artist: artist, song: DeezerClient.top_tracks(artist[:id]).first }
  end

  def top_artists(listenings, limit: 12)
    listenings.joins(:song)
              .where("songs.artist_name !~* ?", Song::COLLAB_PATTERN)
              .group("songs.artist_name")
              .order(Arel.sql("COUNT(*) DESC"))
              .limit(limit)
              .count
              .to_a
  end

  # First visit of the day: refresh the list in the background (the visitor sees yesterday's list)
  def refresh_new_releases_once_a_day
    return unless NewRelease.outdated?
    # Only one refresh at a time, even if several people open the page at the same moment
    return unless Rails.cache.write("new_releases_refresh", true, unless_exist: true, expires_in: 10.minutes)

    RefreshNewReleasesJob.perform_later
  end
end
