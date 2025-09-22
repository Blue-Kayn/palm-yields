class CreateAnalyses < ActiveRecord::Migration[8.0]
  def change
    create_table :analyses do |t|
      t.references :scraped_listing, foreign_key: true, null: true
      t.string  :mode, null: false                  # "buy" | "r2r" | "management"
      t.jsonb   :inputs_json,  default: {}
      t.jsonb   :outputs_json, default: {}
      t.integer :credibility_score
      t.string  :traffic_light
      t.timestamps
    end
  end
end
