class AllowPostsWithoutSong < ActiveRecord::Migration[8.1]
  def change
    change_column_null :posts, :song_id, true
  end
end
