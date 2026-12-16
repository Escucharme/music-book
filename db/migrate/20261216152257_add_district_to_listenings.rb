class AddDistrictToListenings < ActiveRecord::Migration[8.1]
  def change
    add_column :listenings, :district, :string
    add_column :listenings, :city, :string
    add_index :listenings, [:city, :district]
  end
end
