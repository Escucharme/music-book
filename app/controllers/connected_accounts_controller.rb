class ConnectedAccountsController < ApplicationController
  def create
    @connected_account = current_user.connected_accounts.new(connected_account_params)
    @connected_account.provider = "lastfm"

    if @connected_account.save

      redirect_to edit_user_path(current_user), notice: "Last.fm connected!"
    else
      redirect_to edit_user_path(current_user), alert: "Last.fm coul not be connected!"
    end
  end

  def destroy
    @connected_account = current_user.connected_accounts.find(params[:id])
    @connected_account.destroy
    redirect_to edit_user_path(current_user), notice: "Last.fm disconnected"
  end

  private

  def connected_account_params
    params.require(:connected_account).permit(:uid)
  end
end
