class Listening < ApplicationRecord
  belongs_to :user
  belongs_to :song

  SOURCES = %w[musicbook spotify lastfm seed].freeze

  validates :source, inclusion: { in: SOURCES }
  validates :played_at, presence: true

  before_validation :set_played_at
  after_create_commit :locate_later, if: -> { latitude.present? }

  scope :recent, -> { where("played_at >= ?", 7.days.ago) }
  scope :with_location, -> { where.not(latitude: nil, longitude: nil) }
  scope :shared, -> { joins(:user).where(users: { location_sharing: true }) }
  scope :since, ->(time) { where("played_at >= ?", time) }

  scope :within_bounds, ->(bounds) {
    where(latitude: bounds[:south]..bounds[:north],
          longitude: bounds[:west]..bounds[:east])
  }

  # About 10 km around a point: the home page top 10 and Around Me count in the same area
  scope :around, ->(lat, lng) {
    within_bounds(north: lat + 0.09, south: lat - 0.09, east: lng + 0.14, west: lng - 0.14)
  }

  private

  def set_played_at
    self.played_at ||= Time.current
  end

  def locate_later
    LocateListeningJob.perform_later(id)
  end
end
