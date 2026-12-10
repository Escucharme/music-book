class PlaylistSong < ApplicationRecord
  belongs_to :playlist
  belongs_to :song
  belongs_to :added_by, class_name: "User", optional: true

  validates :song_id, uniqueness: { scope: :playlist_id }

  before_create :set_position

  private

  def set_position
    self.position ||= (playlist.playlist_songs.maximum(:position) || 0) + 1
  end
end
