class ApplicationController < ActionController::Base
  layout "application"
  before_action :authenticate_user!
  before_action :configure_permitted_parameters, if: :devise_controller?
  before_action :set_search_results

  protected

  def configure_permitted_parameters
    devise_parameter_sanitizer.permit(:sign_up, keys: [:username])
  end

  private

  def set_search_results
    return if params[:query].blank?

    query = "%#{params[:query]}%"
    lastfm_tracks = LastfmClient.search(params[:query])

    @search_users = User.where("username ILIKE ?", query).limit(5)

    db_artists = Song.where("artist_name ILIKE ?", query).distinct.limit(5).pluck(:artist_name)
    track_artists = lastfm_tracks.map { |track| track[:artist].to_s }
    track_artists = track_artists.select { |artist| artist.downcase.include?(params[:query].downcase) }
    @search_artists = (db_artists + track_artists + LastfmClient.search_artists(params[:query])).uniq(&:downcase).first(5)

    @search_songs = Song.where("title ILIKE ? OR artist_name ILIKE ?", query, query).limit(5)
    @search_lastfm = lastfm_tracks.reject do |track|
      @search_songs.any? { |song| song.title == track[:title] && song.artist_name == track[:artist] }
    end
  end
end
