class ConnectedAccount < ApplicationRecord
  belongs_to :user

  validates :provider, presence: true, inclusion: { in: %w[spotify lastfm] }
  validates :provider, uniqueness: { scope: :user_id }
end
