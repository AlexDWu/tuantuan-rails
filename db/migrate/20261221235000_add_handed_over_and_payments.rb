# frozen_string_literal: true

# A Hand-off records when it was handed over, and the Payments made for it
# (ADR 0007).
class AddHandedOverAndPayments < ActiveRecord::Migration[8.1]
  def change
    add_column :hand_offs, :handed_over_at, :datetime

    create_table :payments do |t|
      t.references :hand_off, null: false, foreign_key: true
      t.integer :amount_cents, null: false
      t.date :paid_on, null: false
      t.string :method_note
      t.timestamps
    end
  end
end
