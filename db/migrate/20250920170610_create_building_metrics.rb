class CreateBuildingMetrics < ActiveRecord::Migration[8.0]
  def change
    create_table :building_metrics do |t|
      t.references :building, null: false, foreign_key: true
      t.references :unit_type, null: false, foreign_key: true
      t.decimal :adr_aed
      t.decimal :occ_low
      t.decimal :occ_base
      t.decimal :occ_high
      t.integer :potential_low_aed
      t.integer :potential_base_aed
      t.integer :potential_high_aed
      t.integer :sample_count
      t.text :last_source_note

      t.timestamps
    end
  end
end
