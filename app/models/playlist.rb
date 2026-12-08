class Playlist < ApplicationRecord
  belongs_to :user
  has_many :playlist_songs, -> { order(:position) }, dependent: :destroy
  has_many :songs, through: :playlist_songs

  validates :name, presence: true

  before_create :set_position

  private

  def set_position
    self.position ||= user.playlists.count + 1
  end
end
