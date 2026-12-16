# Finds the district and city of a listening (in the background, like the covers)
class LocateListeningJob < ApplicationJob
  queue_as :default

  def perform(listening_id)
    listening = Listening.find_by(id: listening_id)
    return if listening.nil? || listening.latitude.nil? || listening.district.present?

    place = MapboxGeocoder.district_for(listening.latitude, listening.longitude)
    listening.update_columns(place) if place
  end
end
