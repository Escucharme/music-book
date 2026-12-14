class User < ApplicationRecord
  has_many :connected_accounts, dependent: :destroy
  has_many :sent_friendships, class_name: "Friendship", foreign_key: :requester_id, dependent: :destroy
  has_many :received_friendships, class_name: "Friendship", foreign_key: :receiver_id, dependent: :destroy
  has_many :posts, dependent: :destroy
  has_many :likes, dependent: :destroy
  has_many :comments, dependent: :destroy
  has_many :listenings, dependent: :destroy
  has_many :be_musics, dependent: :destroy
  has_many :playlists, -> { order(:position) }, dependent: :destroy
  has_many :added_playlist_songs, class_name: "PlaylistSong", foreign_key: :added_by_id, dependent: :nullify
  has_one_attached :photo

  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  validates :username, presence: true, uniqueness: true

  attr_accessor :address

  geocoded_by :address do |user, results|
    if (result = results.first)
      user.latitude = result.latitude.round(2)
      user.longitude = result.longitude.round(2)
      user.city = result.city
    else
      user.errors.add(:address, "not found. Try neighbourhood and city, e.g. Sternschanze, Hamburg")
    end
  end
  after_validation :geocode, if: -> { address.present? }

  def friends
    sent = sent_friendships.where(status: "accepted").pluck(:receiver_id)
    received = received_friendships.where(status: "accepted").pluck(:requester_id)
    User.where(id: sent + received)
  end

  def friendship_with(other_user)
    sent_friendships.find_by(receiver: other_user) || received_friendships.find_by(requester: other_user)
  end

  def pending_requests_count
    received_friendships.where(status: "pending").count
  end
end
