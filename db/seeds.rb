# frozen_string_literal: true

if Rails.env.development?
  Rake::Task["data:import"].invoke("seven_palm_1bed")
end