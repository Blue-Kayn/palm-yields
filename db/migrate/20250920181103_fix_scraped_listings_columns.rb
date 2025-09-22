class FixScrapedListingsColumns < ActiveRecord::Migration[8.0]
  def change
    # Basic fields
    add_column :scraped_listings, :source, :string unless column_exists?(:scraped_listings, :source)
    add_column :scraped_listings, :external_id, :string unless column_exists?(:scraped_listings, :external_id)
    add_column :scraped_listings, :url, :text unless column_exists?(:scraped_listings, :url)
    add_column :scraped_listings, :title, :text unless column_exists?(:scraped_listings, :title)
    add_column :scraped_listings, :building_guess, :string unless column_exists?(:scraped_listings, :building_guess)
    add_column :scraped_listings, :bedrooms_guess, :integer unless column_exists?(:scraped_listings, :bedrooms_guess)
    add_column :scraped_listings, :bathrooms_guess, :decimal unless column_exists?(:scraped_listings, :bathrooms_guess)
    add_column :scraped_listings, :size_sqft, :integer unless column_exists?(:scraped_listings, :size_sqft)
    add_column :scraped_listings, :rent_aed, :integer unless column_exists?(:scraped_listings, :rent_aed)
    add_column :scraped_listings, :price_aed, :integer unless column_exists?(:scraped_listings, :price_aed)

    # JSON payload (Postgres jsonb)
    unless column_exists?(:scraped_listings, :parsed_json)
      add_column :scraped_listings, :parsed_json, :jsonb, default: {}
    end

    # Status
    unless column_exists?(:scraped_listings, :status)
      add_column :scraped_listings, :status, :string, default: "parsed"
    end

    # Foreign keys to buildings / unit_types
    unless column_exists?(:scraped_listings, :matched_building_id)
      add_reference :scraped_listings, :matched_building, foreign_key: { to_table: :buildings }, index: true
    end
    unless column_exists?(:scraped_listings, :matched_unit_type_id)
      add_reference :scraped_listings, :matched_unit_type, foreign_key: { to_table: :unit_types }, index: true
    end
  end
end
