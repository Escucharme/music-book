namespace :songs do
  desc "Fetch Deezer covers for all songs that don't have one"
  task fetch_covers: :environment do
    songs = Song.where(cover_url: [nil, ""])
    puts "#{songs.count} songs without a cover…"

    found = 0
    songs.find_each do |song|
      cover = DeezerClient.cover_for(song.title, song.artist_name)

      if cover
        song.update(cover_url: cover)
        found += 1
        puts "✓ #{song.title} — #{song.artist_name}"
      else
        puts "✗ #{song.title} — #{song.artist_name} (not found)"
      end

      sleep 0.25 # stay under Deezer's limit (about 50 requests / 5 seconds)
    end

    puts "Done! #{found} covers found."
  end
end
