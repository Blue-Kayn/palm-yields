# frozen_string_literal: true
module Parsers
  class BayutParser < BaseParser
    def parse!
      fetch!

      title            = text_at("h1")
      building_guess   = text_at("div[aria-label='Location']") || title
      beds_label       = text_at("span:contains('Bed')") || title
      baths_label      = text_at("span:contains('Bath')")
      size_label       = text_at("span:contains('Area')")
      price_label      = text_at("[aria-label='Price'], ._28ac3a92")

      {
        source: "bayut",
        external_id: extract_external_id,
        url: url,
        title: title,
        building_guess: clean_building(building_guess),
        bedrooms_guess: extract_bedrooms(beds_label || title),
        bathrooms_guess: extract_bathrooms(baths_label || title),
        size_sqft: extract_size(size_label),
        price_aed: extract_price_if_sale(price_label),
        rent_aed:  extract_rent_if_rental(price_label)
      }
    end

    private

    def extract_external_id
      m = url.match(/(\d{6,})\b/)
      m && m[1]
    end

    def clean_building(text)
      text.to_s.gsub(/\s*-\s*Ref.*$/i, "").strip
    end

    def extract_bedrooms(text)
      # Bayut often displays "1 Bed", "2 Beds"
      m = text.to_s.match(/(\d+)\s*Bed/i)
      return m[1].to_i if m
      return 0 if text.to_s.downcase.include?("studio")
      nil
    end

    def extract_bathrooms(text)
      m = text.to_s.match(/(\d+(\.\d+)?)\s*Bath/i)
      m ? m[1].to_f : nil
    end

    def extract_size(text)
      # "750 sqft" or "69 sqm"
      if (m = text.to_s.match(/([\d,\.]+)\s*(sq\s*ft|sqft)/i))
        m[1].gsub(",", "").to_i
      end
    end

    def extract_price_if_sale(text)
      # Heuristic: Bayut usually shows "AED X,XXX,XXX" for sale and "AED X per Year/Month" for rent.
      return nil if text.to_s.downcase.include?("year") || text.to_s.downcase.include?("month")
      integer_from(text)
    end

    def extract_rent_if_rental(text)
      return integer_from(text) if text.to_s.downcase.include?("year") || text.to_s.downcase.include?("month")
      nil
    end
  end
end
