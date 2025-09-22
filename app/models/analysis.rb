class Analysis < ApplicationRecord
  belongs_to :scraped_listing, optional: true
end
