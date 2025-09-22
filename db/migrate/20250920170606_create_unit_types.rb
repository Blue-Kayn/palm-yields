class CreateUnitTypes < ActiveRecord::Migration[8.0]
  def change
    create_table :unit_types do |t|
      t.string :label
      t.integer :bedrooms
      t.decimal :bathrooms
      t.integer :min_size
      t.integer :max_size

      t.timestamps
    end
  end
end
