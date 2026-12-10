class Song < ApplicationRecord
  has_many :posts, dependent: :destroy
  has_many :listenings, dependent: :destroy
  has_many :be_musics, dependent: :destroy
  has_many :playlist_songs, dependent: :destroy
  has_many :playlists, through: :playlist_songs

  validates :title, :artist_name, presence: true
  validates :spotify_id, uniqueness: true, allow_nil: true

  def self.top_from(listenings, limit: 10)
    joins(:listenings)
      .merge(listenings)
      .group(:id)
      .having("COUNT(DISTINCT listenings.user_id) >= 2")
      .select(
        "songs.*",
        "COUNT(listenings.id) AS plays_count",
        "COUNT(DISTINCT listenings.user_id) AS listeners_count",
        "AVG(listenings.latitude) AS lat",
        "AVG(listenings.longitude) AS lng"
      )
      .order("listeners_count DESC, plays_count DESC")
      .limit(limit)
  end

def lastfm_link
    return lastfm_url if lastfm_url.present?

    "https://www.last.fm/music/#{CGI.escape(artist_name)}/_/#{CGI.escape(title)}"

  end
end
