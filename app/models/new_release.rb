class NewRelease < ApplicationRecord
  validates :title, :artist_name, :released_on, presence: true

  # In the order of the Deezer chart
  scope :ordered, -> { order(:position) }

  # True when the list was not refreshed today (first visit of the day)
  def self.outdated?
    last_refresh = maximum(:updated_at)
    last_refresh.nil? || last_refresh.to_date < Date.current
  end
end
