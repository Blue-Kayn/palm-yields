class CreateBuildings < ActiveRecord::Migration[8.0]
  def change
    create_table :buildings do |t|
      t.string :name
      t.string :developer
      t.string :community
      t.string :subcommunity
      t.string :pf_slug
      t.string :bayut_slug
      t.string :dubizzle_slug
      t.decimal :latitude
      t.decimal :longitude

      t.timestamps
    end
  end
end
