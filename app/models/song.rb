class Song < ApplicationRecord
  has_many :posts, dependent: :destroy
  has_many :listenings, dependent: :destroy
  has_many :be_musics, dependent: :destroy
  has_many :playlist_songs, dependent: :destroy
  has_many :playlists, through: :playlist_songs

  # Artist names that are collaborations ("Angèle & Roméo Elvis", "X feat. Y", "A x B")
  COLLAB_PATTERN = '\s(&|x|feat\.?|ft\.?)\s'.freeze

  # Songs of an artist, collaborations included ("Angèle" finds "Angèle & Roméo Elvis")
  scope :by_artist, ->(name) { where("songs.artist_name ILIKE ?", "%#{sanitize_sql_like(name)}%") }

  validates :title, :artist_name, presence: true
  validates :spotify_id, uniqueness: true, allow_nil: true

  after_create_commit :fetch_cover_later, if: -> { cover_url.blank? }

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

  def self.from_params(params)
    if params[:song_id].present?
      find_by(id: params[:song_id])
    elsif params[:title].present? && params[:artist].present?
      song = find_or_create_by(title: params[:title].strip, artist_name: params[:artist].strip)
      return nil unless song.persisted?

      song.update(cover_url: params[:cover_url]) if song.cover_url.blank? && params[:cover_url].present?
      song.update(lastfm_url: params[:lastfm_url]) if song.lastfm_url.blank? && params[:lastfm_url].present?
      song
    end
  end

  def lastfm_link
    return lastfm_url if lastfm_url.present?

    "https://www.last.fm/music/#{CGI.escape(artist_name)}/_/#{CGI.escape(title)}"
  end

  # Search links to open the song in other music apps
  def listen_links
    query = ERB::Util.url_encode("#{title} #{artist_name}")
    {
      spotify: "https://open.spotify.com/search/#{query}",
      deezer: "https://www.deezer.com/search/#{query}",
      tidal: "https://listen.tidal.com/search?q=#{query}",
      soundcloud: "https://soundcloud.com/search/sounds?q=#{query}",
      youtube: "https://music.youtube.com/search?q=#{query}",
      apple: "https://music.apple.com/search?term=#{query}"
    }
  end

  private

  def fetch_cover_later
    FetchSongCoverJob.perform_later(id)
  end
end
