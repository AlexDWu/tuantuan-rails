# frozen_string_literal: true

# Close time is now the Cutoff (GLOSSARY). Orders get a Crew-only note and a
# record of when the Crew last changed them after they were placed.
class CutoffAndCrewChangesToOrders < ActiveRecord::Migration[8.1]
  def change
    rename_column :hauls, :close_time, :cutoff
    add_column :orders, :note, :text
    add_column :orders, :changed_by_crew_at, :datetime
  end
end
