class CreateBeMusics < ActiveRecord::Migration[8.1]
  def change
    create_table :be_musics do |t|
      t.references :user, null: false, foreign_key: true
      t.references :song, null: false, foreign_key: true
      t.date :date

      t.timestamps
    end
    add_index :be_musics, [:user_id, :date], unique: true
  end
end
