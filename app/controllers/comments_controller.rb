class CommentsController < ApplicationController
  def create
    post = Post.find(params[:post_id])
    comment = post.comments.new(comment_params)
    comment.user = current_user
    comment.save

    back_with_comments_open(post)
  end

  def destroy
    comment = current_user.comments.find(params[:id])
    comment.destroy

    back_with_comments_open(comment.post)
  end

  private

  def comment_params
    params.require(:comment).permit(:content)
  end

  # Go back to the page we came from, with this post's comments still open
  def back_with_comments_open(post)
    url = URI(request.referer.presence || posts_url)
    query = Rack::Utils.parse_query(url.query).merge("open_comments" => post.id.to_s)
    url.query = query.to_query
    redirect_to url.to_s, status: :see_other
  end
end
