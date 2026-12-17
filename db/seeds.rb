require "open-uri"
puts "Cleaning database..."
User.destroy_all
Song.destroy_all

# =====================================================================
# HELPERS
# =====================================================================

# Typical listening hours: commute, lunch break, evening, late night
LISTENING_HOURS = [7, 8, 8, 9, 12, 13, 17, 18, 18, 19, 20, 21, 21, 22, 23, 0, 1].freeze

# A random moment on a past day (days_ago >= 1), at a realistic hour
def random_day(days_ago)
  days_ago.days.ago.beginning_of_day + LISTENING_HOURS.sample.hours + rand(0..59).minutes
end

# A random moment between midnight today and now
def random_today
  start = Time.current.beginning_of_day
  Time.zone.at(rand(start.to_f..Time.current.to_f))
end

# Spread listenings over the last 3 months:
# 10% today, 35% this week, 30% this month, 25% older
def random_played_at
  case rand(100)
  when 0...10  then random_today
  when 10...45 then random_day(rand(1..6))
  when 45...75 then random_day(rand(7..29))
  else              random_day(rand(30..90))
  end
end

# Small random offset so listenings are not all on the same point
def jitter
  rand(-0.004..0.004)
end

# =====================================================================
# CITIES & NEIGHBOURHOODS
# =====================================================================
CITIES = {
  "Brussels" => {
    "Ixelles"      => [50.8333, 4.3667],
    "Saint-Gilles" => [50.8270, 4.3450],
    "Schaerbeek"   => [50.8676, 4.3737],
    "Etterbeek"    => [50.8361, 4.3861],
    "Centre"       => [50.8467, 4.3525],
    "Uccle"        => [50.8030, 4.3370],
    "Anderlecht"   => [50.8380, 4.3080]
  },
  "Hamburg" => {
    "St. Pauli"    => [53.5560, 9.9640],
    "Sternschanze" => [53.5630, 9.9650],
    "Altona"       => [53.5500, 9.9350],
    "Ottensen"     => [53.5530, 9.9250],
    "Eimsbüttel"   => [53.5760, 9.9520],
    "HafenCity"    => [53.5410, 9.9990],
    "Winterhude"   => [53.5900, 10.0050],
    "Barmbek"      => [53.5850, 10.0400],
    "St. Georg"    => [53.5550, 10.0110],
    "Eppendorf"    => [53.5880, 9.9850],
    "Harvestehude" => [53.5770, 9.9930],
    "Rotherbaum"   => [53.5680, 9.9890],
    "Uhlenhorst"   => [53.5730, 10.0180],
    "Wilhelmsburg" => [53.4990, 10.0100],
    "Bahrenfeld"   => [53.5650, 9.9100],
    "Hamm"         => [53.5560, 10.0560],
    "Wandsbek"     => [53.5720, 10.0790],
    "Neustadt"     => [53.5500, 9.9850]
  }
}.freeze

# What every district listens to the most (so the n°1 changes from one district to another).
# The first song is the big favourite, the second one comes just after
AREA_FAVOURITES = {
  # Brussels
  "Ixelles"      => ["Balance ton quoi", "Espresso"],
  "Saint-Gilles" => ["Macarena", "Not Like Us"],
  "Schaerbeek"   => ["Malibu", "God's Plan"],
  "Etterbeek"    => ["Levitating", "As It Was"],
  "Centre"       => ["Alors on danse", "Get Lucky"],
  "Uccle"        => ["Bruxelles je t'aime", "Flowers"],
  "Anderlecht"   => ["Papaoutai", "HUMBLE."],
  # Hamburg
  "St. Pauli"    => ["Roller", "SICKO MODE"],
  "Sternschanze" => ["Pocahontas", "Do I Wanna Know?"],
  "Altona"       => ["Emanuela", "Mr. Brightside"],
  "Ottensen"     => ["Haus am See", "bad guy"],
  "Eimsbüttel"   => ["Easy", "Anti-Hero"],
  "HafenCity"    => ["Sky and Sand", "Kerala"],
  "Winterhude"   => ["Cello", "Die With A Smile"],
  "Barmbek"      => ["Lila Wolken", "HUMBLE."],
  "St. Georg"    => ["Remmidemmi (Yippie Yippie Yeah)", "One More Time"],
  "Eppendorf"    => ["Oh Johnny", "Flowers"],
  "Harvestehude" => ["Ding", "As It Was"],
  "Rotherbaum"   => ["Delilah (pull me out of this)", "Levitating"],
  "Uhlenhorst"   => ["Sugar", "Espresso"],
  "Wilhelmsburg" => ["Not Like Us", "Roller"],
  "Bahrenfeld"   => ["Get Lucky", "Pocahontas"],
  "Hamm"         => ["God's Plan", "Easy"],
  "Wandsbek"     => ["Blinding Lights", "Lila Wolken"],
  "Neustadt"     => ["Are You With Me", "Sky and Sand"]
}.freeze

# =====================================================================
# USERS
# =====================================================================
puts "Creating users..."
users_data = [
  # Brussels
  { username: "sarah", first_name: "Sarah", city: "Brussels", area: "Ixelles" },
  { username: "yanis", first_name: "Yanis", city: "Brussels", area: "Saint-Gilles" },
  { username: "emma",  first_name: "Emma",  city: "Brussels", area: "Etterbeek" },
  { username: "max",   first_name: "Max",   city: "Brussels", area: "Schaerbeek" },
  { username: "ines",  first_name: "Inès",  city: "Brussels", area: "Uccle" },
  { username: "noah",  first_name: "Noah",  city: "Brussels", area: "Centre" },
  { username: "chloe", first_name: "Chloé", city: "Brussels", area: "Ixelles" },
  { username: "adam",  first_name: "Adam",  city: "Brussels", area: "Anderlecht" },
  { username: "lina",  first_name: "Lina",  city: "Brussels", area: "Saint-Gilles" },
  { username: "hugo",  first_name: "Hugo",  city: "Brussels", area: "Etterbeek" },
  # Hamburg
  { username: "lukas",  first_name: "Lukas",  city: "Hamburg", area: "St. Pauli" },
  { username: "mia",    first_name: "Mia",    city: "Hamburg", area: "Sternschanze" },
  { username: "jonas",  first_name: "Jonas",  city: "Hamburg", area: "Altona" },
  { username: "lea",    first_name: "Lea",    city: "Hamburg", area: "Ottensen" },
  { username: "finn",   first_name: "Finn",   city: "Hamburg", area: "Eimsbüttel" },
  { username: "hannah", first_name: "Hannah", city: "Hamburg", area: "HafenCity" },
  { username: "paul",   first_name: "Paul",   city: "Hamburg", area: "Winterhude" },
  { username: "emily",  first_name: "Emily",  city: "Hamburg", area: "Barmbek" },
  { username: "tim",    first_name: "Tim",    city: "Hamburg", area: "St. Georg" },
  { username: "sophie", first_name: "Sophie", city: "Hamburg", area: "Eppendorf" },
  { username: "ben",    first_name: "Ben",    city: "Hamburg", area: "Harvestehude" },
  { username: "clara",  first_name: "Clara",  city: "Hamburg", area: "Rotherbaum" },
  { username: "felix",  first_name: "Felix",  city: "Hamburg", area: "Uhlenhorst" },
  { username: "nina",   first_name: "Nina",   city: "Hamburg", area: "Wilhelmsburg" },
  { username: "leon",   first_name: "Leon",   city: "Hamburg", area: "Bahrenfeld" },
  { username: "marie",  first_name: "Marie",  city: "Hamburg", area: "Hamm" },
  { username: "jan",    first_name: "Jan",    city: "Hamburg", area: "Wandsbek" },
  { username: "lara",   first_name: "Lara",   city: "Hamburg", area: "Neustadt" }
]

# Users who get a woman's portrait (the others get a man's)
women = %w[sarah emma ines chloe lina mia lea hannah emily sophie clara nina marie lara]

users = users_data.each_with_index.map do |data, index|
  lat, lng = CITIES[data[:city]][data[:area]]
  user = User.create!(
    email: "#{data[:username]}@musicbook.com",
    password: "123456",
    username: data[:username],
    first_name: data[:first_name],
    city: data[:city],
    latitude: lat,
    longitude: lng,
    location_sharing: true,
    bio: "Music lover from #{data[:area]} 🎧"
  )

  # Profile picture from randomuser.me (free portraits)
  gender = women.include?(data[:username]) ? "women" : "men"
  photo = URI.open("https://randomuser.me/api/portraits/#{gender}/#{index + 10}.jpg")
  user.photo.attach(io: photo, filename: "#{data[:username]}.jpg", content_type: "image/jpeg")

  user
end

users_by_name = users.index_by(&:username)
brussels_users = users.select { |user| user.city == "Brussels" }
hamburg_users  = users.select { |user| user.city == "Hamburg" }
area_of = users_data.to_h { |data| [data[:username], data[:area]] }

# =====================================================================
# SONGS
# [title, artist, genre, scope, popularity 1-5]
# scope: :be = Belgian, :de = German, :global = international
# =====================================================================
puts "Creating songs..."
songs_data = [
  # Belgian
  ["Alors on danse", "Stromae", "pop", :be, 5],
  ["Papaoutai", "Stromae", "pop", :be, 4],
  ["Santé", "Stromae", "pop", :be, 3],
  ["Balance ton quoi", "Angèle", "pop", :be, 4],
  ["Bruxelles je t'aime", "Angèle", "pop", :be, 3],
  ["Tout oublier", "Angèle & Roméo Elvis", "pop", :be, 3],
  ["Malibu", "Roméo Elvis", "rap", :be, 3],
  ["Macarena", "Damso", "rap", :be, 4],
  ["Dilemme", "Lous and the Yakuza", "pop", :be, 2],
  ["Are You With Me", "Lost Frequencies", "electro", :be, 3],
  # German
  ["Roller", "Apache 207", "rap", :de, 5],
  ["Easy", "Cro", "rap", :de, 3],
  ["Haus am See", "Peter Fox", "pop", :de, 4],
  ["Remmidemmi (Yippie Yippie Yeah)", "Deichkind", "electro", :de, 3],
  ["Emanuela", "Fettes Brot", "rap", :de, 3],
  ["Oh Johnny", "Jan Delay", "pop", :de, 2],
  ["Cello", "Udo Lindenberg", "rock", :de, 2],
  ["Lila Wolken", "Marteria", "rap", :de, 3],
  ["Sky and Sand", "Paul Kalkbrenner", "electro", :de, 4],
  ["Sugar", "Robin Schulz", "electro", :de, 3],
  ["Ding", "Seeed", "pop", :de, 2],
  ["Pocahontas", "AnnenMayKantereit", "indie", :de, 3],
  # International
  ["Get Lucky", "Daft Punk", "electro", :global, 4],
  ["One More Time", "Daft Punk", "electro", :global, 3],
  ["Blinding Lights", "The Weeknd", "pop", :global, 5],
  ["Levitating", "Dua Lipa", "pop", :global, 4],
  ["HUMBLE.", "Kendrick Lamar", "rap", :global, 3],
  ["Not Like Us", "Kendrick Lamar", "rap", :global, 4],
  ["bad guy", "Billie Eilish", "pop", :global, 3],
  ["As It Was", "Harry Styles", "pop", :global, 4],
  ["Flowers", "Miley Cyrus", "pop", :global, 3],
  ["Espresso", "Sabrina Carpenter", "pop", :global, 5],
  ["Die With A Smile", "Lady Gaga & Bruno Mars", "pop", :global, 4],
  ["Anti-Hero", "Taylor Swift", "pop", :global, 3],
  ["SICKO MODE", "Travis Scott", "rap", :global, 3],
  ["God's Plan", "Drake", "rap", :global, 3],
  ["Delilah (pull me out of this)", "Fred again..", "electro", :global, 3],
  ["Kerala", "Bonobo", "electro", :global, 2],
  ["Do I Wanna Know?", "Arctic Monkeys", "rock", :global, 4],
  ["Mr. Brightside", "The Killers", "rock", :global, 3]
]

songs_by_scope = Hash.new { |hash, key| hash[key] = [] }
songs = songs_data.map do |title, artist, genre, scope, popularity|
  # The cover right away (not in a background job: the seeds would end before it)
  song = Song.create!(title: title, artist_name: artist, genre: genre,
                      cover_url: DeezerClient.cover_for(title, artist))
  # A song with popularity 5 appears 5 times in the pool → picked 5x more often
  popularity.times { songs_by_scope[scope] << song }
  song
end

# Local songs are more popular in their own city
def pick_song(pools, local_scope, other_scope)
  case rand(100)
  when 0...45  then pools[local_scope].sample
  when 45...95 then pools[:global].sample
  else              pools[other_scope].sample
  end
end

# =====================================================================
# FRIENDSHIPS
# =====================================================================
puts "Creating friendships..."
[
  # Brussels
  %w[sarah yanis accepted], %w[sarah emma accepted], %w[max sarah accepted],
  %w[ines sarah pending], %w[yanis emma accepted], %w[noah sarah accepted],
  %w[chloe yanis accepted], %w[adam max accepted], %w[lina emma accepted],
  %w[hugo noah pending],
  # Hamburg
  %w[lukas mia accepted], %w[lukas jonas accepted], %w[mia lea accepted],
  %w[finn lukas accepted], %w[hannah mia accepted], %w[paul emily accepted],
  %w[emily jonas pending],
  # Brussels ↔ Hamburg
  %w[sarah lukas accepted], %w[yanis mia accepted], %w[hannah emma pending]
].each do |requester, receiver, status|
  Friendship.create!(requester: users_by_name[requester], receiver: users_by_name[receiver], status: status)
end

# =====================================================================
# POSTS, LIKES, COMMENTS
# =====================================================================
puts "Creating posts..."
captions = ["Perfect for the morning commute 🚋", "On repeat since this morning", "This track 🔥",
            "Sunday vibes", "Can't stop listening", nil]

posts = users.flat_map do |user|
  songs.sample(2).map do |song|
    Post.create!(user: user, song: song, caption: captions.sample)
  end
end

posts.each do |post|
  neighbours = post.user.city == "Brussels" ? brussels_users : hamburg_users
  (neighbours - [post.user]).sample(rand(0..4)).each do |liker|
    Like.create!(user: liker, post: post)
  end
end

posts.sample(12).each do |post|
  commenter = (users - [post.user]).sample
  Comment.create!(user: commenter, post: post,
                  content: ["Love it!", "Didn't know this one 😍", "Such a vibe", "Adding it to my playlist"].sample)
end

# =====================================================================
# LISTENINGS (Around me)
# =====================================================================
puts "Creating listenings..."
rows = []
songs_by_title = songs.index_by(&:title)

# A song for a listening in this district: often one of its favourites, otherwise the usual mix
def pick_for_area(area, pools, local, other, songs_by_title)
  favourite, second = AREA_FAVOURITES[area]
  case rand(100)
  when 0...25  then songs_by_title[favourite]
  when 25...38 then songs_by_title[second]
  else              pick_song(pools, local, other)
  end
end

{ "Brussels" => [brussels_users, :be, :de], "Hamburg" => [hamburg_users, :de, :be] }.each do |city, (city_users, local, other)|
  areas = CITIES[city]

  # 1. History: about 120 listenings per district over the last 3 months
  (areas.size * 120).times do
    user = city_users.sample
    # 60% at home, 40% somewhere else in the city (work, bars, friends...)
    area = rand(100) < 60 ? area_of[user.username] : areas.keys.sample
    lat, lng = areas[area]
    rows << {
      user_id: user.id,
      song_id: pick_for_area(area, songs_by_scope, local, other, songs_by_title).id,
      source: "seed",
      played_at: random_played_at,
      latitude: lat + jitter,
      longitude: lng + jitter
    }
  end

  # 2. Hotspots this week: in every district, its favourite played by 3 to 6 people close to each other
  #    (a bar, a park…). They make the red circles on the map, and every district has a clear n°1
  areas.each do |area, (lat, lng)|
    song = songs_by_title[AREA_FAVOURITES[area].first]
    city_users.sample(rand(3..6)).each do |user|
      rand(1..3).times do
        rows << {
          user_id: user.id,
          song_id: song.id,
          source: "seed",
          played_at: random_day(rand(1..6)),
          latitude: lat + rand(-0.0015..0.0015),
          longitude: lng + rand(-0.0015..0.0015)
        }
      end
    end
  end

  # 3. "Live": 3 songs played by several people in the last hour,
  #    so the "Last hour" filter always shows something
  songs_by_scope[local].uniq.sample(2).push(songs_by_scope[:global].uniq.sample).each do |song|
    city_users.sample(rand(3..5)).each do |user|
      lat, lng = areas[area_of[user.username]]
      rows << {
        user_id: user.id,
        song_id: song.id,
        source: "seed",
        played_at: rand(1..55).minutes.ago,
        latitude: lat + jitter,
        longitude: lng + jitter
      }
    end
  end
end

# insert_all creates all rows in one SQL query (much faster than 2000 create!)
Listening.insert_all(rows)

# =====================================================================
# BEMUSICS (today)
# =====================================================================
puts "Creating BeMusics..."
# Never for lukas: the demo account posts its BeMusic live
(brussels_users.sample(6) + (hamburg_users - [users_by_name["lukas"]]).sample(5)).each do |user|
  BeMusic.create!(user: user, song: songs.sample)
end

# =====================================================================
# PLAYLISTS
# =====================================================================
puts "Creating playlists..."
sarah = users_by_name["sarah"]
yanis = users_by_name["yanis"]
lukas = users_by_name["lukas"]

playlist = Playlist.create!(user: sarah, name: "Sunday morning", mood: "chill")
songs.sample(4).each { |song| PlaylistSong.create!(playlist: playlist, song: song, added_by: sarah) }

playlist2 = Playlist.create!(user: yanis, name: "Running 10K", mood: "energy")
songs.sample(5).each { |song| PlaylistSong.create!(playlist: playlist2, song: song, added_by: yanis) }

playlist3 = Playlist.create!(user: lukas, name: "Hafen nights", mood: "party")
songs.sample(6).each { |song| PlaylistSong.create!(playlist: playlist3, song: song, added_by: lukas) }

# Mia: 2 playlists of 10 songs each
mia = users_by_name["mia"]
mia_playlists = {
  ["Schanze evenings", "chill"] => ["Pocahontas", "Haus am See", "Do I Wanna Know?", "Kerala", "Lila Wolken",
                                    "Sky and Sand", "As It Was", "Ding", "bad guy", "Cello"],
  ["Hamburg rap nights", "party"] => ["Roller", "Easy", "Emanuela", "SICKO MODE", "Not Like Us",
                                      "God's Plan", "HUMBLE.", "Remmidemmi (Yippie Yippie Yeah)", "Oh Johnny", "Macarena"]
}
mia_playlists.each do |(name, mood), titles|
  playlist = Playlist.create!(user: mia, name: name, mood: mood)
  titles.each { |title| PlaylistSong.create!(playlist: playlist, song: songs_by_title.fetch(title), added_by: mia) }
end

puts "Done! #{User.count} users, #{Song.count} songs, #{Post.count} posts, " \
     "#{Listening.count} listenings, #{Friendship.count} friendships."
