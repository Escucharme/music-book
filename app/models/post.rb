class Post < ApplicationRecord
  belongs_to :user
  belongs_to :song
  has_many :likes, dependent: :destroy
  has_many :comments, dependent: :destroy

  validates :caption, length: { maximum: 280 }
end
