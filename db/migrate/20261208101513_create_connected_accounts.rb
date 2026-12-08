class CreateConnectedAccounts < ActiveRecord::Migration[8.1]
  def change
    create_table :connected_accounts do |t|
      t.references :user, null: false, foreign_key: true
      t.string :provider
      t.string :uid
      t.string :access_token
      t.string :refresh_token
      t.datetime :expires_at

      t.timestamps
    end
    add_index :connected_accounts, [:user_id, :provider], unique: true
  end
end
