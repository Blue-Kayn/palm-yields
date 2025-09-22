class AddStatsJsonToBuildingMetrics < ActiveRecord::Migration[8.0]
   def change
    add_column :building_metrics, :stats_json, :jsonb, default: {}, null: false unless column_exists?(:building_metrics, :stats_json)
    add_index  :building_metrics, :stats_json, using: :gin unless index_exists?(:building_metrics, :stats_json)
  end
end
