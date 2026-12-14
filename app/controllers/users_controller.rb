class UsersController < ApplicationController
  def show
    @user = User.find(params[:id])
    @posts = @user.posts.order(created_at: :desc)
    @player_user = @user
    @playlists = @user.playlists
    @friends = @user.friends
    @pending_requests = current_user.received_friendships.where(status: "pending")
  end

  def edit
    @user = current_user
    @lastfm_account = current_user.connected_accounts.find_by(provider: "lastfm")
    @connected_account = ConnectedAccount.new
  end

  def update
    @user = current_user
    if @user.update(user_params)
      redirect_to user_path(@user), notice: "profile updated successfully!"
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def user_params
    params.require(:user).permit(:username, :first_name, :last_name, :bio, :city, :location_sharing, :public_profile, :photo)
  end
end
