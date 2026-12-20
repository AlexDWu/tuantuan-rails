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

ActiveRecord::Schema[8.1].define(version: 2026_12_21_100000) do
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

  create_table "haul_former_link_names", force: :cascade do |t|
    t.integer "haul_id", null: false
    t.string "link_name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["haul_id", "link_name"], name: "index_haul_former_link_names_on_haul_id_and_link_name", unique: true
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
    t.index ["link_name"], name: "index_haulers_on_link_name", unique: true
  end

  create_table "hauls", force: :cascade do |t|
    t.string "name"
    t.datetime "close_time"
    t.string "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "hauler_id", null: false
    t.string "link_name", null: false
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

  create_table "item_orders", force: :cascade do |t|
    t.integer "order_id", null: false
    t.integer "item_id", null: false
    t.integer "quantity"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["item_id"], name: "index_item_orders_on_item_id"
    t.index ["order_id"], name: "index_item_orders_on_order_id"
  end

  create_table "items", force: :cascade do |t|
    t.string "name"
    t.integer "max_quantity"
    t.integer "haul_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["haul_id"], name: "index_items_on_haul_id"
  end

  create_table "orders", force: :cascade do |t|
    t.integer "user_id", null: false
    t.integer "haul_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["haul_id"], name: "index_orders_on_haul_id"
    t.index ["user_id", "haul_id"], name: "index_orders_on_user_id_and_haul_id", unique: true
  end

  create_table "sessions", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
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
  add_foreign_key "haul_former_link_names", "hauls"
  add_foreign_key "hauler_former_link_names", "haulers"
  add_foreign_key "hauls", "haulers"
  add_foreign_key "identities", "users"
  add_foreign_key "item_orders", "items"
  add_foreign_key "item_orders", "orders"
  add_foreign_key "items", "hauls"
  add_foreign_key "orders", "hauls"
  add_foreign_key "orders", "users"
  add_foreign_key "sessions", "users"
end
