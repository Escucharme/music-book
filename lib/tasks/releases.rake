namespace :releases do
  desc "Refresh the New releases list (Deezer)"
  task refresh: :environment do
    RefreshNewReleasesJob.perform_now
    puts "#{NewRelease.count} new releases saved."
  end
end
