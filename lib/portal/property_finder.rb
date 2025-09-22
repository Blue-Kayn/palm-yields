# lib/portal/property_finder.rb
require "uri"

module Portal
  class PropertyFinder
    # URL token stoplist and strong mappings live at class level
    JUNK_TOKENS = %w[
      for rent sale apartment apartments villa villas townhouse town house
      flat studio studios dubai uae plp en ar palm jumeirah the al in on at by near
    ].freeze

    KNOWN_MAP = [
      [/\bseven\s*palm\b/i, "Seven Palm Jumeirah"],
      [/\bfive\s*palm\b/i,  "Five Palm Jumeirah"],
      [/palm\s*tower/i,     "The Palm Tower"]
    ].freeze

    attr_reader :url
    def initialize(url) = @url = url

    # Public API expected by the controller
    def parse
      {
        source: "pf",
        url: url,
        external_id: extract_external_id(url),
        fetch_meta: fetch_note,
        blocked: false,
        building_guess: guess_building_from_url(url),
        bedrooms_guess: guess_bedrooms_from_url(url), # may be nil
        title: "Property (PF)"
      }
    end

    # Backward-compat if something calls parse!
    def parse! = parse

    private

    def headless_enabled? = ENV["HEADLESS_SCRAPER"].to_s == "1"
    def fetch_note = { note: headless_enabled? ? "headless" : "headless_disabled" }

    def extract_external_id(u)
      path = URI.parse(u).path rescue ""
      File.basename(path).to_s[/(\d+)(?:\.html)?\z/, 1]
    end

    def guess_building_from_url(u)
      path  = URI.parse(u).path rescue ""
      slug  = File.basename(path).sub(/\.html\z/, "")
      parts = slug.split("-")
      parts.pop if parts.last&.match?(/\A\d+\z/) # trim numeric id

      filtered = parts.reject { |t| JUNK_TOKENS.include?(t.downcase) }
      joined   = filtered.join(" ")

      KNOWN_MAP.each { |rx, name| return name if joined =~ rx }

      titled = filtered.map(&:capitalize).join(" ").strip
      titled.empty? ? nil : titled
    rescue
      nil
    end

    # very light bedroom inference from slug (helps when present)
    def guess_bedrooms_from_url(u)
      s = u.downcase
      return 0 if s.include?("studio")
      return 1 if s.match?(/\b1[- ]?bed/i) || s.include?("1br")
      return 2 if s.match?(/\b2[- ]?bed/i) || s.include?("2br")
      return 3 if s.match?(/\b3[- ]?bed/i) || s.include?("3br")
      nil
    end
  end
end
