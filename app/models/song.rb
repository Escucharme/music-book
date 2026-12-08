class Song < ApplicationRecord
  has_many :posts, dependent: :destroy
  has_many :listenings, dependent: :destroy
  has_many :be_musics, dependent: :destroy
  has_many :playlist_songs, dependent: :destroy
  has_many :playlists, through: :playlist_songs

  validates :title, :artist_name, presence: true
  validates :spotify_id, uniqueness: true, allow_nil: true
end
