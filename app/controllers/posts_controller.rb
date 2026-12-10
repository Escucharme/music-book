class PostsController < ApplicationController
  def index
    @posts = Post.order(created_at: :desc)
    @post = Post.new
    @be_music = BeMusic.new
    @be_musics = BeMusic.today.includes(:user, :song).order(created_at: :desc)
    @my_be_music = BeMusic.today.find_by(user: current_user)
  end

  def create
    @post = Post.new(post_params)
    @post.user = current_user
    if @post.save
      redirect_to posts_path
    else
      @posts = Post.order(created_at: :desc)
      render :index, status: :unprocessable_entity
    end
  end

  private

  def post_params
    params.require(:post).permit(:song_id, :caption)
  end
end
