class FriendshipsController < ApplicationController
  def create
    @user = User.find(params[:user_id])
    @friendship = Friendship.new
    @friendship.requester = current_user
    @friendship.receiver = @user
    if @friendship.save
      redirect_to user_path(@user), notice: "friend request sent!"
    else
      redirect_to user_path(@user), alert: "could not send friend request."
    end
  end

  def update
    @friendship = Friendship.find(params[:id])
    if @friendship.receiver == current_user
      @friendship.update(status: "accepted")
      redirect_to user_path(current_user), notice: "friend request accepted!", status: :see_other
    else
      redirect_to user_path(current_user), alert: "not allowed", status: :see_other
    end
  end

  def destroy
    @friendship = Friendship.find(params[:id])
    if @friendship.requester == current_user || @friendship.receiver == current_user
      if @friendship.status == "pending"
        message = "friend request declined"
      else
        message = "friend removed"
      end
      @friendship.destroy
      redirect_to user_path(current_user), notice: message, status: :see_other
    else
      redirect_to user_path(current_user), alert: "not allowed", status: :see_other
    end
  end
end
