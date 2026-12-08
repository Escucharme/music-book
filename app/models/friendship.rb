class Friendship < ApplicationRecord
  belongs_to :requester, class_name: "User"
  belongs_to :receiver, class_name: "User"

  STATUSES = %w[pending accepted declined].freeze

  validates :status, inclusion: { in: STATUSES }
  validates :receiver_id, uniqueness: { scope: :requester_id }
  validate :cannot_add_yourself

  private

  def cannot_add_yourself
    errors.add(:receiver, "can't be yourself") if requester_id == receiver_id
  end
end
