# frozen_string_literal: true

# "Haul" is the glossary term for one trip's worth of products (see GLOSSARY.md).
class RenameRunsToHauls < ActiveRecord::Migration[8.1]
  def change
    rename_table :runs, :hauls
    rename_column :items, :run_id, :haul_id
    rename_column :orders, :run_id, :haul_id
  end
end
