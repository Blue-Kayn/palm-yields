# config/initializers/headless_browser.rb
# frozen_string_literal: true
#
# Optional headless setup. Safe if gems are missing.
# Enable with:  HEADLESS_SCRAPER=1
# Optional: set Chrome path explicitly on Windows:
#   CHROME_PATH="C:\Program Files\Google\Chrome\Application\chrome.exe"
#
Rails.application.config.x.headless_scraper_enabled = ENV["HEADLESS_SCRAPER"].to_s == "1"
Rails.application.config.x.chrome_path = ENV["CHROME_PATH"].presence
