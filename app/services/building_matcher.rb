# frozen_string_literal: true
class BuildingMatcher
  Match = Struct.new(:building, :unit_type, :confidence, keyword_init: true)

  def self.call(building_guess:, bedrooms_guess:)
    return Match.new(building: nil, unit_type: nil, confidence: 0.0) if building_guess.blank?

    b = exact_building(building_guess) || fuzzy_building(building_guess)
    ut = bedrooms_guess.present? ? UnitType.find_by(bedrooms: bedrooms_guess.to_i) : nil

    confidence = 0.0
    confidence += 0.7 if b.present?
    confidence += 0.3 if ut.present?

    Match.new(building: b, unit_type: ut, confidence: confidence.clamp(0.0, 1.0))
  end

  def self.exact_building(name)
    Building.where("LOWER(name) = ?", name.to_s.downcase).first
  end

  def self.fuzzy_building(name)
    # Simple ILIKE fallback. (You can later add pg_trgm for better fuzzy.)
    Building.where("name ILIKE ?", "%#{name}%").first
  end
end
