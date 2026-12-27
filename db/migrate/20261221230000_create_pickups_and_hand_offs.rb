# frozen_string_literal: true

# Pickup spots (a Hauler's saved places), Pickups (a spot at a start time,
# offered by any number of Hauls), and Hand-offs: one Customer receiving their
# Orders from a Hauler at one Pickup. An Order joins the Hand-off for its
# Customer and chosen Pickup. Delivery Hand-offs (a date instead of a Pickup,
# with a fee) and handed-over times and Payments come later on this table.
class CreatePickupsAndHandOffs < ActiveRecord::Migration[8.1]
  def change
    create_table :pickup_spots do |t|
      t.references :hauler, null: false, foreign_key: true
      t.string :name, null: false
      t.text :address
      t.text :notes
      t.timestamps
    end

    create_table :pickups do |t|
      t.references :pickup_spot, null: false, foreign_key: true
      t.datetime :starts_at, null: false
      t.timestamps
    end

    create_table :haul_pickups do |t|
      t.references :haul, null: false, foreign_key: true, index: false
      t.references :pickup, null: false, foreign_key: true
      t.timestamps
    end
    add_index :haul_pickups, %i[haul_id pickup_id], unique: true

    create_table :hand_offs do |t|
      t.references :hauler, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      # Blank only for a Delivery Hand-off, once Delivery exists.
      t.references :pickup, foreign_key: true, index: false
      t.timestamps
    end
    add_index :hand_offs, %i[pickup_id user_id], unique: true

    add_reference :orders, :hand_off, foreign_key: true
  end
end
