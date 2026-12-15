class Playlist < ApplicationRecord
  MOODS = %w[chill energy party focus sad romantic workout].freeze

  belongs_to :user
  has_many :playlist_songs, -> { order(:position) }, dependent: :destroy
  has_many :songs, through: :playlist_songs

  validates :name, presence: true, length: { maximum: 50 }
  validates :mood, inclusion: { in: MOODS }, allow_blank: true
  validates :description, length: { maximum: 300 }, allow_blank: true

  scope :visible, -> { where(is_public: true) }

  before_create :set_position

  def owned_by?(other_user)
    user == other_user
  end

  private

  def set_position
    self.position ||= (user.playlists.maximum(:position) || 0) + 1
  end
end
