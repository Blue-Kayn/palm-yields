# frozen_string_literal: true
class ListingNormalizer
  Normalized = Struct.new(
    :source, :external_id, :url, :title,
    :building_guess, :bedrooms_guess, :bathrooms_guess, :size_sqft,
    :price_aed, :rent_aed,
    keyword_init: true
  )

  def self.call(parsed_hash)
    return if parsed_hash.blank?

    building_guess = normalize_building(parsed_hash[:building_guess] || parsed_hash[:title])

    bedrooms = parsed_hash[:bedrooms_guess]
    if bedrooms.nil?
      # try to infer from title as last resort
      bedrooms = infer_bedrooms_from_title(parsed_hash[:title])
    end

    Normalized.new(
      source: parsed_hash[:source],
      external_id: parsed_hash[:external_id],
      url: parsed_hash[:url],
      title: parsed_hash[:title]&.strip,
      building_guess: building_guess,
      bedrooms_guess: bedrooms,
      bathrooms_guess: parsed_hash[:bathrooms_guess],
      size_sqft: parsed_hash[:size_sqft],
      price_aed: parsed_hash[:price_aed],
      rent_aed: parsed_hash[:rent_aed]
    )
  end

  def self.normalize_building(text)
    return nil if text.blank?
    t = text.dup
    t.gsub!(/\s*\(\s*Dubai\s*\)\s*$/i, "")
    t.gsub!(/\s*,\s*Dubai\s*$/i, "")
    t.gsub!(/\s*United Arab Emirates\s*$/i, "")
    t.gsub!(/\s*UAE\s*$/i, "")
    t.strip
  end

  def self.infer_bedrooms_from_title(title)
    return nil if title.blank?
    return 0 if title.downcase.include?("studio")
    if (m = title.match(/(\d+)\s*(br|bed|bedroom)s?/i))
      m[1].to_i
    end
  end
end
