class ScrapedListing < ApplicationRecord
   belongs_to :matched_building,  class_name: "Building",  optional: true
  belongs_to :matched_unit_type, class_name: "UnitType",  optional: true

  has_one :analysis
end
