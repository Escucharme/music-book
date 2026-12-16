namespace :listenings do
  desc "Find the district and city of every listening that has a position"
  task locate: :environment do
    listenings = Listening.with_location.where(district: nil)
    puts "#{listenings.count} listenings to locate…"

    listenings.find_each do |listening|
      place = MapboxGeocoder.district_for(listening.latitude, listening.longitude)
      listening.update_columns(place) if place
    end

    puts Listening.group(:city, :district).count.sort_by { |_, n| -n }.first(15).map { |(c, d), n| "#{c} / #{d}: #{n}" }
  end
end
