# Fills the new_releases table with 8 Deezer releases (run once a day)
class RefreshNewReleasesJob < ApplicationJob
  queue_as :default

  LIMIT = 8

  def perform
    releases = DeezerClient.chart_releases
    return if releases.empty? # Deezer unreachable: keep yesterday's list

    # Releases of the last 30 days first (chart order), then the most recent ones to always have 8
    recent = releases.select { |release| release[:released_on] >= 30.days.ago.to_date }
    older = (releases - recent).sort_by { |release| release[:released_on] }.reverse
    picked = (recent + older).first(LIMIT)

    NewRelease.transaction do
      NewRelease.delete_all
      picked.each_with_index do |release, index|
        NewRelease.create!(release.merge(position: index + 1))
      end
    end
  end
end
