class CreateScrapedListings < ActiveRecord::Migration[8.0]
  def change
    create_table :scraped_listings do |t|
      t.timestamps
    end
  end
end
