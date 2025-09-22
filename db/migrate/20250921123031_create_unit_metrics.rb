class CreateUnitMetrics < ActiveRecord::Migration[8.0]
  def change
    create_table :unit_metrics do |t|
      t.string  :building, null: false
      t.string  :unit_type, null: false  # e.g., "1BR"
      t.date    :snapshot_on, null: false
      t.string  :source
      t.string  :currency, default: "AED"

      t.decimal :adr, precision: 10, scale: 2
      t.integer :occupancy_pct
      t.decimal :bathrooms, precision: 4, scale: 1
      t.integer :bedrooms
      t.integer :accommodates
      t.integer :days_available
      t.integer :revenue_potential # store in AED

      t.timestamps
    end

    add_index :unit_metrics, [:building, :unit_type, :snapshot_on, :adr, :occupancy_pct, :days_available, :revenue_potential],
      unique: true, name: "idx_unit_metrics_dedupe"
  end
end
