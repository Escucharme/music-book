class PostsController < ApplicationController
  def index
    load_feed
    @song = Song.from_params(params)   # song chosen with "Post it", or nil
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

  # My city, or the most active city this week if I didn't set one
  def top_city
    current_user.city.presence ||
      Listening.recent.joins(:user).where.not(users: { city: [nil, ""] })
               .group("users.city").order(Arel.sql("COUNT(*) DESC")).limit(1).pluck("users.city").first
  end

  # Top 10 songs this week among the users of that city (at least 2 listeners, like Around Me)
  def city_top_songs
    return Song.none if @top_city.blank?

    listenings = Listening.recent.joins(:user).where(users: { city: @top_city })
    Song.top_from(listenings)
  end
end
