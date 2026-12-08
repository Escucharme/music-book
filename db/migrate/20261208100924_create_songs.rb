class CreateSongs < ActiveRecord::Migration[8.1]
  def change
    create_table :songs do |t|
      t.string :title
      t.string :artist_name
      t.string :genre
      t.string :spotify_id
      t.string :cover_url

      t.timestamps
    end
    add_index :songs, :spotify_id, unique: true
  end
end
