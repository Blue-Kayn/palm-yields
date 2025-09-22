# frozen_string_literal: true
namespace :data do
  desc "Import a dataset declared in config/data_manifest.yml, e.g., rails data:import[seven_palm_1bed]"
  task :import, [:dataset_key] => :environment do |_, args|
    abort "Usage: rails data:import[DATASET_KEY]" if args[:dataset_key].blank?
    puts "Importing dataset: #{args[:dataset_key]}"
    DataImporter.new(args[:dataset_key]).call
    puts "Done."
  end
end
