class NowPlayingController < ApplicationController
  def show
    user = params[:user_id].present? ? User.find(params[:user_id]) : current_user
    account = user.connected_accounts.find_by(provider: "lastfm")
    return render json: { connected: false } unless account

    track = LastfmClient.new(account.uid).current_track
    record_listening(user, track) if track && track[:playing] && user == current_user

    render json: { connected: true, track: track }
  end

  private

  def record_listening(user, track)
    song = Song.find_or_create_by(title: track[:title], artist_name: track[:artist])
    return unless song.persisted?

    song.update(cover_url: track[:cover_url]) if song.cover_url.blank? && track[:cover_url]

    last = user.listenings.order(played_at: :desc).first
    return if last && last.song_id == song.id && last.played_at > 10.minutes.ago

    latitude, longitude = listening_location(user)

    user.listenings.create(
      song: song,
      source: "lastfm",
      played_at: Time.current,
      latitude: latitude,
      longitude: longitude
    )
  end

  # Where the song is heard: the browser's position (rounded) if sent, otherwise the home neighbourhood.
  # Nothing at all if the user doesn't share.
  def listening_location(user)
    return [nil, nil] unless user.location_sharing

    if params[:latitude].present? && params[:longitude].present?
      [params[:latitude].to_f.round(2), params[:longitude].to_f.round(2)]
    else
      [user.latitude, user.longitude]
    end
  end
end
