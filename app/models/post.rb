class Post < ApplicationRecord
  belongs_to :user
  belongs_to :song, optional: true
  has_many :likes, dependent: :destroy
  has_many :comments, dependent: :destroy

  validates :caption, length: { maximum: 280 }
  validate :song_or_caption

  private

  # A post needs at least a song or a text
  def song_or_caption
    return if song.present? || caption.present?

    errors.add(:base, "Add a song or write something.")
  end
end
