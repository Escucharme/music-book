class BeMusic < ApplicationRecord
  belongs_to :user
  belongs_to :song

  validates :date, presence: true, uniqueness: { scope: :user_id }

  before_validation :set_date

  scope :today, -> { where(date: Date.current) }

  private

  def set_date
    self.date ||= Date.current
  end
end
