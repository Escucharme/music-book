# Finds the cover of a song on Deezer, in the background
class FetchSongCoverJob < ApplicationJob
  queue_as :default

  def perform(song_id)
    song = Song.find_by(id: song_id)
    return if song.nil? || song.cover_url.present?

    cover = DeezerClient.cover_for(song.title, song.artist_name)
    song.update(cover_url: cover) if cover
  end
end
