class Song < ApplicationRecord
  has_many :posts, dependent: :destroy
  has_many :listenings, dependent: :destroy
  has_many :be_musics, dependent: :destroy

  validates :title, :artist_name, presence: true
  validates :spotify_id, uniqueness: true, allow_nil: true
end
