class CreateListenings < ActiveRecord::Migration[8.1]
  def change
    create_table :listenings do |t|
      t.references :user, null: false, foreign_key: true
      t.references :song, null: false, foreign_key: true
      t.datetime :played_at
      t.string :source
      t.float :latitude
      t.float :longitude

      t.timestamps
    end
    add_index :listenings, :played_at
    add_index :listenings, [:latitude, :longitude]
  end
end
