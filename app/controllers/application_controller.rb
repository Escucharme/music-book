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
    @search_users = User.where("username ILIKE ?", query)
    @search_songs = Song.where("title ILIKE ?", query)
    @search_artists = Song.where("artist_name ILIKE ?", query).distinct.pluck(:artist_name)
  end

end
