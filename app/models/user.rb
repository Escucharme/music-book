class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  has_many :connected_accounts, dependent: :destroy
  has_many :sent_friendships, class_name: "Friendship", foreign_key: :requester_id, dependent: :destroy
  has_many :received_friendships, class_name: "Friendship", foreign_key: :receiver_id, dependent: :destroy

  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  validates :username, presence: true, uniqueness: true

  def friends
    sent = sent_friendships.where(status: "accepted").pluck(:receiver_id)
    received = received_friendships.where(status: "accepted").pluck(:requester_id)
    User.where(id: sent + received)
  end
end
