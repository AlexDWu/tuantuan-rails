# frozen_string_literal: true

# A copied Haul or Product remembers the one it came from (ADR 0008), so a
# Product can be followed across Hauls.
class AddCopiedFromToHaulsAndProducts < ActiveRecord::Migration[8.1]
  def change
    add_reference :hauls, :copied_from, foreign_key: { to_table: :hauls, on_delete: :nullify }
    add_reference :products, :copied_from, foreign_key: { to_table: :products, on_delete: :nullify }
  end
end
