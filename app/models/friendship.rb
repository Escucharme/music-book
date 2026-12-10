class Friendship < ApplicationRecord
  belongs_to :requester, class_name: "User"
  belongs_to :receiver, class_name: "User"

  STATUSES = %w[pending accepted declined].freeze

  validates :status, inclusion: { in: STATUSES }
  validates :receiver_id, uniqueness: { scope: :requester_id }
  validate :cannot_add_yourself
  after_save_commit :send_request_badge

  private

  def cannot_add_yourself
    errors.add(:receiver, "can't be yourself") if requester_id == receiver_id
  end

  def send_request_badge
    broadcast_replace_to receiver, "friend_requests",
                         target: "request_badge",
                         partial: "shared/request_badge",
                         locals: { user: receiver }
  end
end
