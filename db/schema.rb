# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.0].define(version: 2025_09_21_123031) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "analyses", force: :cascade do |t|
    t.bigint "scraped_listing_id"
    t.string "mode", null: false
    t.jsonb "inputs_json", default: {}
    t.jsonb "outputs_json", default: {}
    t.integer "credibility_score"
    t.string "traffic_light"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["scraped_listing_id"], name: "index_analyses_on_scraped_listing_id"
  end

  create_table "building_metrics", force: :cascade do |t|
    t.bigint "building_id", null: false
    t.bigint "unit_type_id", null: false
    t.decimal "adr_aed"
    t.decimal "occ_low"
    t.decimal "occ_base"
    t.decimal "occ_high"
    t.integer "potential_low_aed"
    t.integer "potential_base_aed"
    t.integer "potential_high_aed"
    t.integer "sample_count"
    t.text "last_source_note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "stats_json", default: {}, null: false
    t.index ["building_id"], name: "index_building_metrics_on_building_id"
    t.index ["stats_json"], name: "index_building_metrics_on_stats_json", using: :gin
    t.index ["unit_type_id"], name: "index_building_metrics_on_unit_type_id"
  end

  create_table "buildings", force: :cascade do |t|
    t.string "name"
    t.string "developer"
    t.string "community"
    t.string "subcommunity"
    t.string "pf_slug"
    t.string "bayut_slug"
    t.string "dubizzle_slug"
    t.decimal "latitude"
    t.decimal "longitude"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "scraped_listings", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "source"
    t.string "external_id"
    t.text "url"
    t.text "title"
    t.string "building_guess"
    t.integer "bedrooms_guess"
    t.decimal "bathrooms_guess"
    t.integer "size_sqft"
    t.integer "rent_aed"
    t.integer "price_aed"
    t.jsonb "parsed_json", default: {}
    t.string "status", default: "parsed"
    t.bigint "matched_building_id"
    t.bigint "matched_unit_type_id"
    t.index ["matched_building_id"], name: "index_scraped_listings_on_matched_building_id"
    t.index ["matched_unit_type_id"], name: "index_scraped_listings_on_matched_unit_type_id"
  end

  create_table "unit_metrics", force: :cascade do |t|
    t.string "building", null: false
    t.string "unit_type", null: false
    t.date "snapshot_on", null: false
    t.string "source"
    t.string "currency", default: "AED"
    t.decimal "adr", precision: 10, scale: 2
    t.integer "occupancy_pct"
    t.decimal "bathrooms", precision: 4, scale: 1
    t.integer "bedrooms"
    t.integer "accommodates"
    t.integer "days_available"
    t.integer "revenue_potential"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["building", "unit_type", "snapshot_on", "adr", "occupancy_pct", "days_available", "revenue_potential"], name: "idx_unit_metrics_dedupe", unique: true
  end

  create_table "unit_types", force: :cascade do |t|
    t.string "label"
    t.integer "bedrooms"
    t.decimal "bathrooms"
    t.integer "min_size"
    t.integer "max_size"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  add_foreign_key "analyses", "scraped_listings"
  add_foreign_key "building_metrics", "buildings"
  add_foreign_key "building_metrics", "unit_types"
  add_foreign_key "scraped_listings", "buildings", column: "matched_building_id"
  add_foreign_key "scraped_listings", "unit_types", column: "matched_unit_type_id"
end
