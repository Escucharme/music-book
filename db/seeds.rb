puts "Cleaning database..."
User.destroy_all
Song.destroy_all

# ---------- USERS ----------
puts "Creating users..."
neighbourhoods = {
  "Ixelles"      => [50.8333, 4.3667],
  "Saint-Gilles" => [50.8270, 4.3450],
  "Schaerbeek"   => [50.8676, 4.3737],
  "Etterbeek"    => [50.8361, 4.3861],
  "Centre"       => [50.8467, 4.3525],
  "Uccle"        => [50.8030, 4.3370],
  "Anderlecht"   => [50.8380, 4.3080]
}

users_data = [
  { username: "sarah", first_name: "Sarah", city: "Ixelles" },
  { username: "yanis", first_name: "Yanis", city: "Saint-Gilles" },
  { username: "emma",  first_name: "Emma",  city: "Etterbeek" },
  { username: "max",   first_name: "Max",   city: "Schaerbeek" },
  { username: "ines",  first_name: "Inès",  city: "Uccle" }
]

users = users_data.map do |data|
  lat, lng = neighbourhoods[data[:city]]
  User.create!(
    email: "#{data[:username]}@musicbook.com",
    password: "123456",
    username: data[:username],
    first_name: data[:first_name],
    city: data[:city],
    latitude: lat,
    longitude: lng,
    location_sharing: true,
    bio: "Music lover from #{data[:city]} 🎧"
  )
end
sarah, yanis, emma, max, ines = users

# ---------- SONGS ----------
puts "Creating songs..."
songs_data = [
  ["Alors on danse", "Stromae", "pop"],
  ["Balance ton quoi", "Angèle", "pop"],
  ["Macarena", "Damso", "rap"],
  ["Malibu", "Roméo Elvis", "rap"],
  ["Get Lucky", "Daft Punk", "electro"],
  ["Blinding Lights", "The Weeknd", "pop"],
  ["Levitating", "Dua Lipa", "pop"],
  ["HUMBLE.", "Kendrick Lamar", "rap"],
  ["One More Time", "Daft Punk", "electro"],
  ["bad guy", "Billie Eilish", "pop"]
]

songs = songs_data.map do |title, artist, genre|
  Song.create!(title: title, artist_name: artist, genre: genre)
end

# ---------- FRIENDSHIPS ----------
puts "Creating friendships..."
Friendship.create!(requester: sarah, receiver: yanis, status: "accepted")
Friendship.create!(requester: sarah, receiver: emma,  status: "accepted")
Friendship.create!(requester: max,   receiver: sarah, status: "accepted")
Friendship.create!(requester: ines,  receiver: sarah, status: "pending")
Friendship.create!(requester: yanis, receiver: emma,  status: "accepted")

# ---------- POSTS, LIKES, COMMENTS ----------
puts "Creating posts..."
captions = ["Parfait pour le tram 🚋", "En boucle depuis ce matin", "Ce son 🔥", "Vibes du dimanche", nil]

posts = users.flat_map do |user|
  songs.sample(2).map do |song|
    Post.create!(user: user, song: song, caption: captions.sample)
  end
end

posts.each do |post|
  (users - [post.user]).sample(rand(0..3)).each do |liker|
    Like.create!(user: liker, post: post)
  end
end

posts.sample(5).each do |post|
  commenter = (users - [post.user]).sample
  Comment.create!(user: commenter, post: post, content: ["Trop bien !", "Je connaissais pas 😍", "Grave"].sample)
end

# ---------- LISTENINGS (Around me) ----------
puts "Creating listenings..."
200.times do
  lat, lng = neighbourhoods.values.sample
  Listening.create!(
    user: users.sample,
    song: songs.sample,
    source: "seed",
    played_at: rand(0..7).days.ago - rand(0..23).hours,
    latitude: lat + rand(-0.005..0.005),
    longitude: lng + rand(-0.005..0.005)
  )
end

# ---------- BEMUSICS (today) ----------
puts "Creating BeMusics..."
[sarah, yanis, emma, max].each do |user|
  BeMusic.create!(user: user, song: songs.sample)
end

# ---------- PLAYLISTS ----------
puts "Creating playlists..."
playlist = Playlist.create!(user: sarah, name: "Sunday morning", mood: "chill")
songs.sample(4).each { |song| PlaylistSong.create!(playlist: playlist, song: song, added_by: sarah) }

playlist2 = Playlist.create!(user: yanis, name: "Running 10K", mood: "energy")
songs.sample(5).each { |song| PlaylistSong.create!(playlist: playlist2, song: song, added_by: yanis) }

puts "Done! #{User.count} users, #{Song.count} songs, #{Post.count} posts, #{Listening.count} listenings."
