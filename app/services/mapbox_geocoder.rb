require "net/http"

# Asks Mapbox in which district (neighbourhood) and city a point is. Works everywhere in the world.
# Countries cut cities differently: in Brussels a Mapbox "place" is a small commune (= a district),
# in Hamburg it is the whole city. So we look at the size of the place to decide.
# Kept 30 days in cache, by points about 100 m apart
class MapboxGeocoder
  URL = "https://api.mapbox.com/geocoding/v5/mapbox.places/%<lng>s,%<lat>s.json"
  SMALL_PLACE_KM2 = 150 # smaller than this: the place is a district, not a city

  # => { district: "Saint-Gilles", city: "Brussels-Capital" } or nil
  def self.district_for(lat, lng)
    lat = lat.to_f.round(3)
    lng = lng.to_f.round(3)

    Rails.cache.fetch(["district-v2", lat, lng], expires_in: 30.days, skip_nil: true) do
      features = fetch(lat, lng)
      find = ->(type) { features.find { |f| f["place_type"].include?(type) } }
      place = find.call("place")
      region = find.call("region")
      sub = find.call("neighborhood") || find.call("locality")

      if place && region && small?(place, lat)
        { district: place["text"], city: region["text"] }
      elsif place
        { district: (sub || place)["text"], city: place["text"] }
      end
    end
  rescue StandardError => e
    Rails.logger.warn("MapboxGeocoder: #{e.message}")
    nil
  end

  def self.fetch(lat, lng)
    uri = URI(format(URL, lat: lat, lng: lng))
    uri.query = URI.encode_www_form(types: "neighborhood,locality,place,region", language: "en",
                                    access_token: ENV["MAPBOX_API_KEY"])
    JSON.parse(Net::HTTP.get(uri))["features"] || []
  end

  # Area of the rectangle around the place, in km² (1° of latitude ≈ 111 km)
  def self.small?(place, lat)
    west, south, east, north = place["bbox"]
    return false unless west

    width = (east - west) * 111 * Math.cos(lat * Math::PI / 180)
    height = (north - south) * 111
    width * height < SMALL_PLACE_KM2
  end
end
