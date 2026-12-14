class UsersController < ApplicationController
 def show
    @user = User.find(params[:id])
    @player_user = @user
    @pending_requests = current_user.received_friendships.where(status: "pending")
    @can_see_details = can_see_details?(@user)
    return unless @can_see_details

    @posts = @user.posts.order(created_at: :desc)
    @playlists = @user == current_user ? @user.playlists : @user.playlists.visible
    @friends = @user.friends
  end

  def edit
    @user = current_user
    @lastfm_account = current_user.connected_accounts.find_by(provider: "lastfm")
    @connected_account = ConnectedAccount.new
  end

  def update
    @user = current_user
    if @user.update(user_params)
      notice = @user.address.present? ? "location updated: #{@user.city}" : "profile updated successfully!"
      redirect_to user_path(@user), notice: notice
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def can_see_details?(user)
    user == current_user || user.public_profile || current_user.friends.include?(user)
  end

  def user_params
    params.require(:user).permit(:username, :first_name, :last_name, :bio, :address, :location_sharing,
                                 :public_profile, :photo)
  end
end
