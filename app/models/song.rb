class Song < ApplicationRecord
  validates :title, :artist_name, presence: true
  validates :spotify_id, uniqueness: true, allow_nil: true
end
