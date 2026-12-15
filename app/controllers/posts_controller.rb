class PostsController < ApplicationController
  def index
    load_feed
    @song = Song.from_params(params) # song chosen with "Post it", or nil
    @post = Post.new(song: @song)
  end

  def create
    @post = current_user.posts.new(post_params)

    if @post.save
      redirect_to posts_path, notice: "Posted!"
    else
      load_feed
      @song = @post.song
      render :index, status: :unprocessable_entity
    end
  end

  def destroy
    post = current_user.posts.find(params[:id])
    post.destroy
    redirect_to posts_path, notice: "Post deleted.", status: :see_other
  end

  private

  def post_params
    params.require(:post).permit(:song_id, :caption)
  end

  # Everything the feed page needs (also used when a post fails)
  def load_feed
    author_ids = current_user.friends.ids + [current_user.id]

    @posts = Post.where(user_id: author_ids)
                 .includes(:user, :song, :likes, comments: :user)
                 .order(created_at: :desc)

    @be_music = BeMusic.new
    @be_musics = BeMusic.today.where(user_id: author_ids).includes(:user, :song).order(created_at: :desc)
    @my_be_music = BeMusic.today.find_by(user: current_user)
    @top_city = top_city
    @city_top = city_top_songs
  end

  # My city from the profile, only for the title "Top 10 in …"
  def top_city
    current_user.city.presence
  end

  # Top 10 songs this week heard about 10 km around me (same area as Around Me, at least 2 listeners)
  def city_top_songs
    return Song.none if current_user.latitude.blank? || current_user.longitude.blank?

    listenings = Listening.recent.with_location.around(current_user.latitude, current_user.longitude)
    Song.top_from(listenings)
  end
end
