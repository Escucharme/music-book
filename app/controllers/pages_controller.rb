class PagesController < ApplicationController
  skip_before_action :authenticate_user!, only: [ :home ]

  # Landing page: the real top 5 of the most active city this week, shown on a drawn map
  def home
    listenings = Listening.recent.with_location.shared
    @city = busiest_city(listenings)

    if @city
      # Middle of that city = average position of its users
      lat, lng = User.where(city: @city).where.not(latitude: nil).pick("AVG(latitude)", "AVG(longitude)")
      listenings = listenings.around(lat, lng)
    end

    @hero_songs = Song.top_from(listenings, limit: 5).to_a
    @listeners = listenings.distinct.count(:user_id)
  end

  private

  # The city with the most different listeners this week (nil if nobody)
  def busiest_city(listenings)
    listenings.where.not(users: { city: [nil, ""] })
              .group("users.city")
              .distinct
              .count(:user_id)
              .max_by { |_city, count| count }
              &.first
  end
end
