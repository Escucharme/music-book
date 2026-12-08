class CreatePlaylists < ActiveRecord::Migration[8.1]
  def change
    create_table :playlists do |t|
      t.references :user, null: false, foreign_key: true
      t.string :name
      t.text :description
      t.string :mood
      t.boolean :ai_generated, default: false
      t.string :spotify_id
      t.integer :position

      t.timestamps
    end
  end
end
