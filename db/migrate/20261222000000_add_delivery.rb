# frozen_string_literal: true

# Delivery (ADR 0004): a Haul offers Delivery on a date, the Hauler has a flat
# delivery fee, and a Hand-off is either at a Pickup or by Delivery on a date,
# holding that Delivery's fee.
class AddDelivery < ActiveRecord::Migration[8.1]
  def change
    add_column :haulers, :delivery_fee_cents, :integer, null: false, default: 0
    add_column :hauls, :delivery_on, :date

    add_column :hand_offs, :delivered_on, :date
    add_column :hand_offs, :delivery_fee_cents, :integer
    add_index :hand_offs, %i[hauler_id user_id delivered_on], unique: true
    add_check_constraint :hand_offs, '(pickup_id IS NULL) <> (delivered_on IS NULL)',
                         name: 'hand_off_pickup_or_delivery'
  end
end
