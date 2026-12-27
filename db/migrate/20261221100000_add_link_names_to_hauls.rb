# frozen_string_literal: true

# Each Haul gets a readable link name, unique within its Hauler, for
# /<hauler>/<haul>. Hauler and Haul link names that have been renamed away
# are kept so old links still redirect (ADR 0002).
class AddLinkNamesToHauls < ActiveRecord::Migration[8.1]
  def up
    add_column :hauls, :link_name, :string
    execute "UPDATE hauls SET link_name = 'haul-' || id"
    change_column_null :hauls, :link_name, false
    add_index :hauls, %i[hauler_id link_name], unique: true

    create_table :hauler_former_link_names do |t|
      t.references :hauler, null: false, foreign_key: true
      t.string :link_name, null: false
      t.timestamps
      t.index :link_name, unique: true
    end

    create_table :haul_former_link_names do |t|
      t.references :haul, null: false, foreign_key: true, index: false # the unique pair index covers it
      t.string :link_name, null: false
      t.timestamps
      t.index %i[haul_id link_name], unique: true
    end
  end

  def down
    drop_table :haul_former_link_names
    drop_table :hauler_former_link_names
    remove_index :hauls, %i[hauler_id link_name]
    remove_column :hauls, :link_name
  end
end
