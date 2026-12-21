# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_22_000000) do
  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "crew_memberships", force: :cascade do |t|
    t.integer "hauler_id", null: false
    t.integer "user_id", null: false
    t.string "role", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["hauler_id", "user_id"], name: "index_crew_memberships_on_hauler_id_and_user_id", unique: true
    t.index ["hauler_id"], name: "index_crew_memberships_one_owner_per_hauler", unique: true, where: "role = 'owner'"
    t.index ["user_id"], name: "index_crew_memberships_on_user_id"
  end

  create_table "customer_memberships", force: :cascade do |t|
    t.integer "hauler_id", null: false
    t.integer "user_id", null: false
    t.string "status", default: "active", null: false
    t.datetime "joined_at", null: false
    t.integer "delivery_fee_cents"
    t.text "delivery_address"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["hauler_id", "user_id"], name: "index_customer_memberships_on_hauler_id_and_user_id", unique: true
    t.index ["user_id"], name: "index_customer_memberships_on_user_id"
  end

  create_table "hand_offs", force: :cascade do |t|
    t.integer "hauler_id", null: false
    t.integer "user_id", null: false
    t.integer "pickup_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "handed_over_at"
    t.date "delivered_on"
    t.integer "delivery_fee_cents"
    t.index ["hauler_id", "user_id", "delivered_on"], name: "index_hand_offs_on_hauler_id_and_user_id_and_delivered_on", unique: true
    t.index ["hauler_id"], name: "index_hand_offs_on_hauler_id"
    t.index ["pickup_id", "user_id"], name: "index_hand_offs_on_pickup_id_and_user_id", unique: true
    t.index ["user_id"], name: "index_hand_offs_on_user_id"
    t.check_constraint "(pickup_id IS NULL) <> (delivered_on IS NULL)", name: "hand_off_pickup_or_delivery"
  end

  create_table "haul_former_link_names", force: :cascade do |t|
    t.integer "haul_id", null: false
    t.string "link_name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["haul_id", "link_name"], name: "index_haul_former_link_names_on_haul_id_and_link_name", unique: true
  end

  create_table "haul_pickups", force: :cascade do |t|
    t.integer "haul_id", null: false
    t.integer "pickup_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["haul_id", "pickup_id"], name: "index_haul_pickups_on_haul_id_and_pickup_id", unique: true
    t.index ["pickup_id"], name: "index_haul_pickups_on_pickup_id"
  end

  create_table "hauler_former_link_names", force: :cascade do |t|
    t.integer "hauler_id", null: false
    t.string "link_name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["hauler_id"], name: "index_hauler_former_link_names_on_hauler_id"
    t.index ["link_name"], name: "index_hauler_former_link_names_on_link_name", unique: true
  end

  create_table "haulers", force: :cascade do |t|
    t.string "name", null: false
    t.string "link_name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "join_token", null: false
    t.string "visitor_view", default: "hidden", null: false
    t.integer "delivery_fee_cents", default: 0, null: false
    t.index ["join_token"], name: "index_haulers_on_join_token", unique: true
    t.index ["link_name"], name: "index_haulers_on_link_name", unique: true
  end

  create_table "hauls", force: :cascade do |t|
    t.string "name"
    t.datetime "cutoff"
    t.string "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "hauler_id", null: false
    t.integer "copied_from_id"
    t.string "link_name", null: false
    t.date "delivery_on"
    t.index ["copied_from_id"], name: "index_hauls_on_copied_from_id"
    t.index ["hauler_id", "link_name"], name: "index_hauls_on_hauler_id_and_link_name", unique: true
    t.index ["hauler_id"], name: "index_hauls_on_hauler_id"
  end

  create_table "identities", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "provider", null: false
    t.string "uid", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["provider", "uid"], name: "index_identities_on_provider_and_uid", unique: true
    t.index ["user_id"], name: "index_identities_on_user_id"
  end

  create_table "order_lines", force: :cascade do |t|
    t.integer "order_id", null: false
    t.integer "product_id", null: false
    t.decimal "quantity", precision: 10, scale: 3, default: "0.0", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "size_id"
    t.integer "unit_price_cents", default: 0, null: false
    t.text "note"
    t.index ["order_id"], name: "index_order_lines_on_order_id"
    t.index ["product_id"], name: "index_order_lines_on_product_id"
    t.index ["size_id"], name: "index_order_lines_on_size_id"
  end

  create_table "orders", force: :cascade do |t|
    t.integer "user_id", null: false
    t.integer "haul_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "note"
    t.datetime "changed_by_crew_at"
    t.integer "hand_off_id"
    t.index ["hand_off_id"], name: "index_orders_on_hand_off_id"
    t.index ["haul_id"], name: "index_orders_on_haul_id"
    t.index ["user_id", "haul_id"], name: "index_orders_on_user_id_and_haul_id", unique: true
  end

  create_table "payments", force: :cascade do |t|
    t.integer "hand_off_id", null: false
    t.integer "amount_cents", null: false
    t.date "paid_on", null: false
    t.string "method_note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["hand_off_id"], name: "index_payments_on_hand_off_id"
  end

  create_table "pickup_spots", force: :cascade do |t|
    t.integer "hauler_id", null: false
    t.string "name", null: false
    t.text "address"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["hauler_id"], name: "index_pickup_spots_on_hauler_id"
  end

  create_table "pickups", force: :cascade do |t|
    t.integer "pickup_spot_id", null: false
    t.datetime "starts_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["pickup_spot_id"], name: "index_pickups_on_pickup_spot_id"
  end

  create_table "products", force: :cascade do |t|
    t.string "name", null: false
    t.decimal "limit", precision: 10, scale: 3
    t.integer "haul_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "copied_from_id"
    t.index ["copied_from_id"], name: "index_products_on_copied_from_id"
    t.index ["haul_id"], name: "index_products_on_haul_id"
  end

  create_table "sessions", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "sizes", force: :cascade do |t|
    t.integer "product_id", null: false
    t.string "name", null: false
    t.integer "price_cents", null: false
    t.decimal "units", precision: 10, scale: 3, default: "1.0", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["product_id"], name: "index_sizes_on_product_id"
  end

  create_table "users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "phone", null: false
    t.string "name"
    t.index ["phone"], name: "index_users_on_phone", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "crew_memberships", "haulers"
  add_foreign_key "crew_memberships", "users"
  add_foreign_key "customer_memberships", "haulers"
  add_foreign_key "customer_memberships", "users"
  add_foreign_key "hand_offs", "haulers"
  add_foreign_key "hand_offs", "pickups"
  add_foreign_key "hand_offs", "users"
  add_foreign_key "haul_former_link_names", "hauls"
  add_foreign_key "haul_pickups", "hauls"
  add_foreign_key "haul_pickups", "pickups"
  add_foreign_key "hauler_former_link_names", "haulers"
  add_foreign_key "hauls", "haulers"
  add_foreign_key "hauls", "hauls", column: "copied_from_id", on_delete: :nullify
  add_foreign_key "identities", "users"
  add_foreign_key "order_lines", "orders"
  add_foreign_key "order_lines", "products"
  add_foreign_key "order_lines", "sizes"
  add_foreign_key "orders", "hand_offs"
  add_foreign_key "orders", "hauls"
  add_foreign_key "orders", "users"
  add_foreign_key "payments", "hand_offs"
  add_foreign_key "pickup_spots", "haulers"
  add_foreign_key "pickups", "pickup_spots"
  add_foreign_key "products", "hauls"
  add_foreign_key "products", "products", column: "copied_from_id", on_delete: :nullify
  add_foreign_key "sessions", "users"
  add_foreign_key "sizes", "products"
end
