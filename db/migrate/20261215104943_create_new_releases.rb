class CreateNewReleases < ActiveRecord::Migration[8.1]
  def change
    create_table :new_releases do |t|
      t.bigint :deezer_id
      t.string :title
      t.string :artist_name
      t.string :cover_url
      t.string :record_type
      t.date :released_on
      t.integer :position

      t.timestamps
    end
  end
end
