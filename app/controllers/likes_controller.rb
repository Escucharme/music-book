class LikesController < ApplicationController
  def create
    @post = Post.find(params[:post_id])
    @like = Like.new
    @like.post = @post
    @like.user = current_user
    @like.save
    redirect_back fallback_location: posts_path, status: :see_other
  end

  def destroy
    @like = current_user.likes.find_by(id: params[:id])
    @like&.destroy
    redirect_back fallback_location: posts_path, status: :see_other
  end
end
