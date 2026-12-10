# frozen_string_literal: true

# A Customer has at most one order per haul. The composite index also covers
# lookups by user_id, so the single-column index goes.
class AddUniqueIndexToOrdersOnUserAndHaul < ActiveRecord::Migration[8.1]
  def change
    add_index :orders, %i[user_id haul_id], unique: true
    remove_index :orders, :user_id
  end
end
