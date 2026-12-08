class AddUniqueIndexToSongsSpotifyId < ActiveRecord::Migration[8.1]
  def change
    add_index :songs, :spotify_id, unique: true
  end
end
