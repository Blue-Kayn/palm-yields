# config/initializers/scrape.rb
# Centralized runtime flags for scraping.

Rails.application.configure do
  # Turn on/off our headless (Ferrum) fallback.
  config.x.headless_scraper_enabled = ENV["HEADLESS_SCRAPER"].to_s == "1"

  # Optional explicit Chrome path (Windows-friendly).
  # Example: C:\Program Files\Google\Chrome\Application\chrome.exe
  config.x.chrome_path = ENV["CHROME_PATH"].presence

  # Primary unblocker / rendering provider.
  # Supported values: "scraperapi", "scrapingbee" (or leave blank to disable).
  config.x.scrape_provider = ENV["SCRAPE_PROVIDER"].to_s.presence

  # API key for the chosen provider.
  config.x.scrape_api_key = ENV["SCRAPE_API_KEY"].to_s.presence

  # Country code for egress IP (e.g., "ae").
  config.x.scrape_country = ENV["SCRAPE_COUNTRY"].to_s.presence

  # Optional fully custom gateway base URL if you proxy via your server.
  # If set, your gateway must accept ?url=... and perform JS rendering/unblocking.
  config.x.scrape_gateway_url = ENV["SCRAPE_GATEWAY_URL"].to_s.presence
end
