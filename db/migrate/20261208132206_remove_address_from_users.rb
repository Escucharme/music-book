class RemoveAddressFromUsers < ActiveRecord::Migration[8.1]
  def change
    remove_column :users, :address, :string
  end
end
