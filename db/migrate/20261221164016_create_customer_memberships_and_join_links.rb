# frozen_string_literal: true

# Customers and how a Hauler lets people in (ADR 0006): each Hauler gets a
# resettable Join Link token and a setting for what Visitors see, and a
# Customer membership links a person to a Hauler as active or removed.
class CreateCustomerMembershipsAndJoinLinks < ActiveRecord::Migration[8.1]
  def change
    change_table :haulers, bulk: true do |t|
      t.string :join_token
      t.string :visitor_view, null: false, default: 'hidden'
      t.index :join_token, unique: true
    end

    reversible do |dir|
      dir.up do
        select_values('SELECT id FROM haulers').each do |id|
          update("UPDATE haulers SET join_token = #{quote(SecureRandom.base58(24))} WHERE id = #{id.to_i}")
        end
      end
    end
    change_column_null :haulers, :join_token, false

    create_table :customer_memberships do |t|
      t.references :hauler, null: false, foreign_key: true, index: false # the unique pair index covers it
      t.references :user, null: false, foreign_key: true
      t.string :status, null: false, default: 'active'
      t.datetime :joined_at, null: false
      t.integer :delivery_fee_cents # blank: the Hauler's flat fee
      t.text :delivery_address
      t.timestamps
      t.index %i[hauler_id user_id], unique: true
    end
  end
end
