# frozen_string_literal: true
module Parsers
  class PropertyFinderParser < BaseParser
    def parse!
      fetch!

      # If PF served a blocked/placeholder page, try headless render once.
      if blocked_or_placeholder?
        Rails.logger.info("[PF Parser] Blocked/placeholder detected. Trying headless…")
        if (rendered = HeadlessFetcher.get_rendered_html(url))
          @doc = Nokogiri::HTML(rendered)
        else
          Rails.logger.warn("[PF Parser] Headless returned nil.")
        end
      end

      # If still not a real listing after headless, fall back to SLUG (guaranteed matchable string)
      unless rendered_ok?
        Rails.logger.warn("[PF Parser] Still no real listing DOM. Falling back to slug.")
        slug = SlugExtractor.from_pf(url)
        return base_payload(
          title: "Property (PF)",
          building_guess: slug[:building_guess],
          bedrooms: nil, bathrooms: nil, size_sqft: nil,
          price_aed: nil, rent_aed: nil
        )
      end

      # ----- Prefer JSON-LD, then DOM -----
      ld       = json_ld_listing
      title    = ld&.dig("name") || extract_title_from_dom

      building = clean_building(
        text_at("[data-testid='listing-location']") ||
        ld&.dig("address", "streetAddress") ||
        ld&.dig("address", "addressLocality") ||
        ld&.dig("address") ||
        title
      )

      beds  = extract_bedrooms(ld&.dig("numberOfBedrooms") || ld&.dig("numberOfRooms") || text_at_icon("bedroom") || title)
      baths = extract_bathrooms(ld&.dig("numberOfBathroomsTotal") || ld&.dig("numberOfBathrooms") || text_at_icon("bathroom") || title)
      size  = extract_size(ld&.dig("floorSize", "value") || text_at_icon("area") || doc.at_css("li:contains('sqft')")&.text)

      price_node = text_at("[data-testid='listing-price']") || text_at(".price")
      price_aed  = extract_price_if_sale(price_node || ld&.dig("price") || ld&.dig("offers","price"))
      rent_aed   = extract_rent_if_rental(price_node || ld&.dig("price") || ld&.dig("offers","price"))

      # Fallback: rental URL but price text didn’t include “/year”
      if rent_aed.nil? && url.include?("/rent/")
        if (bare = (price_node || "").to_s[/AED\s*([\d,]+)/i, 1])
          rent_aed = bare.delete(",").to_i
        end
      end

      base_payload(
        title: title.presence || "Property (PF)",
        building_guess: building,
        bedrooms: beds, bathrooms: baths, size_sqft: size,
        price_aed: price_aed, rent_aed: rent_aed
      )
    end

    private

    # === Robust blocked/loaded checks ===

    # Page is clearly a PF placeholder (e.g. “JavaScript is disabled”) OR has none of the key listing elements.
    def blocked_or_placeholder?
      disabled_title = doc.at("title")&.text&.match?(/javascript is disabled/i)
      key_nodes_absent = !rendered_ok?
      disabled_title || key_nodes_absent
    end

    # We consider the page “rendered” if any real listing signals are present.
    def rendered_ok?
      return true if json_ld_listing
      return true if doc.at_css("[data-testid='listing-price']")
      return true if doc.at_css("h1[data-testid='listing-title']")
      return true if doc.at_css("[data-testid='listing-location']")
      false
    end

    # === Helpers ===

    def base_payload(title:, building_guess:, bedrooms:, bathrooms:, size_sqft:, price_aed:, rent_aed:)
      {
        source: "pf",
        external_id: extract_external_id,
        url: url,
        title: title,
        building_guess: building_guess,
        bedrooms_guess: bedrooms,
        bathrooms_guess: bathrooms,
        size_sqft: size_sqft,
        price_aed: price_aed,
        rent_aed: rent_aed
      }
    end

    def extract_title_from_dom
      text_at("h1, h1[data-testid='listing-title']") || doc.at("title")&.text&.strip
    end

    def text_at_icon(kind)
      text_at("[data-testid='listing-details__icon-#{kind}'] ~ span")
    end

    def json_ld_listing
      blocks = doc.css('script[type="application/ld+json"]').filter_map do |s|
        begin
          JSON.parse(s.text)
        rescue JSON::ParserError
          nil
        end
      end
      blocks.find { |j| j.is_a?(Hash) && j["@type"].to_s.downcase.include?("offer") } ||
      blocks.find { |j| j.is_a?(Hash) && %w[Product Residence Apartment Place House].include?(j["@type"]) }
    end

    def extract_external_id
      if (m = url.match(/(\d{6,})\b/))
        return m[1]
      end
      meta = doc.at_css("meta[property='og:url']")&.[]("content").to_s
      if (m2 = meta.match(/(\d{6,})\b/))
        return m2[1]
      end
      nil
    end

    def clean_building(text)
      return nil if text.blank?
      s = text.to_s
      return nil if s.match?(/javascript is disabled/i) # never keep the placeholder
      s.gsub(/\s+for\s+sale.*$/i, "")
       .gsub(/\s+for\s+rent.*$/i, "")
       .gsub(/\s*-\s*Ref.*$/i, "")
       .gsub(/\s*,\s*Dubai\s*$/i, "")
       .strip
    end

    def extract_bedrooms(val)
      s = val.to_s
      return 0 if s.downcase.include?("studio")
      if (m = s.match(/(\d+)\s*(br|bed|bedroom)s?/i))
        m[1].to_i
      elsif s.match?(/^\d+$/)
        s.to_i
      end
    end

    def extract_bathrooms(val)
      s = val.to_s
      if (m = s.match(/(\d+(\.\d+)?)\s*(bath|ba|bathroom)s?/i))
        m[1].to_f
      elsif s.match?(/^\d+(\.\d+)?$/)
        s.to_f
      end
    end

    def extract_size(val)
      s = val.to_s
      if (m = s.match(/([\d,\.]+)\s*(sq\s*ft|sqft)/i))
        m[1].gsub(",", "").to_i
      elsif s.match?(/^\d+(\.\d+)?$/)
        s.to_f.round
      end
    end

    def extract_price_if_sale(text)
      s = text.to_s.downcase
      return nil if s.include?("per year") || s.include?("per month") || s.include?("/year") || s.include?("/month")
      integer_from(text)
    end

    # Dubai rentals are usually priced /year; we accept /month and convert at controller if needed.
    def extract_rent_if_rental(text)
      s = text.to_s.downcase
      return integer_from(text) if s.include?("per year") || s.include?("/year")
      return integer_from(text) if s.include?("per month") || s.include?("/month")
      nil
    end
  end
end
