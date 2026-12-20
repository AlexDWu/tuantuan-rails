# frozen_string_literal: true

# Hauls belong to a Hauler, run by its Crew, instead of to one person
# (ADR 0005). There is no production data, so existing Hauls and everything in
# them are deleted rather than migrated.
class CreateHaulersAndCrew < ActiveRecord::Migration[8.1]
  def up
    create_table :haulers do |t|
      t.string :name, null: false
      t.string :link_name, null: false
      t.timestamps
      t.index :link_name, unique: true
    end

    create_table :crew_memberships do |t|
      t.references :hauler, null: false, foreign_key: true, index: false # the unique pair index covers it
      t.references :user, null: false, foreign_key: true
      t.string :role, null: false
      t.timestamps
      t.index %i[hauler_id user_id], unique: true
      t.index :hauler_id, unique: true, where: "role = 'owner'", name: 'index_crew_memberships_one_owner_per_hauler'
    end

    %w[item_orders orders items hauls].each { |table| execute "DELETE FROM #{table}" }
    remove_reference :hauls, :user, foreign_key: true, index: true
    add_reference :hauls, :hauler, null: false, foreign_key: true # rubocop:disable Rails/NotNullColumn -- the table is empty
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
