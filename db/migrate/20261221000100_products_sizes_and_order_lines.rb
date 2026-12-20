# frozen_string_literal: true

# Item becomes Product, ItemOrder becomes Order line, and Products get Sizes
# with prices (spec #13, "Hauls, Products, Sizes" and "Orders").
#
# There's no production data. Existing dev Products get one "Each" Size at $0
# so their Order lines still point somewhere.
class ProductsSizesAndOrderLines < ActiveRecord::Migration[8.1]
  def up
    rename_table :items, :products
    rename_column :products, :max_quantity, :limit
    change_column :products, :limit, :decimal, precision: 10, scale: 3
    change_column_null :products, :name, false, 'Product'
    execute "UPDATE active_storage_attachments SET record_type = 'Product' WHERE record_type = 'Item'"

    create_table :sizes do |t|
      t.references :product, null: false, foreign_key: true
      t.string :name, null: false
      t.integer :price_cents, null: false
      t.decimal :units, precision: 10, scale: 3, null: false, default: 1
      t.timestamps
    end

    rename_table :item_orders, :order_lines
    rename_column :order_lines, :item_id, :product_id
    change_column :order_lines, :quantity, :decimal, precision: 10, scale: 3, null: false, default: 0
    add_reference :order_lines, :size, foreign_key: true
    add_column :order_lines, :unit_price_cents, :integer, null: false, default: 0
    add_column :order_lines, :note, :text

    execute <<~SQL.squish
      INSERT INTO sizes (product_id, name, price_cents, units, created_at, updated_at)
      SELECT id, 'Each', 0, 1, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP FROM products
    SQL
    execute <<~SQL.squish
      UPDATE order_lines SET size_id = (SELECT sizes.id FROM sizes WHERE sizes.product_id = order_lines.product_id)
    SQL
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
