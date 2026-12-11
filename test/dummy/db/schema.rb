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

ActiveRecord::Schema[8.0].define(version: 2026_12_12_000000) do
  create_table "page_attachments", force: :cascade do |t|
    t.string "name"
    t.integer "page_id"
  end

  create_table "page_fields", force: :cascade do |t|
    t.string "name"
    t.string "content"
    t.integer "page_id"
    t.index ["page_id", "name", "content"], name: "index_page_fields_on_page_id_and_name_and_content"
  end

  create_table "page_parts", force: :cascade do |t|
    t.string "name", limit: 100
    t.string "filter_id", limit: 25
    t.text "content"
    t.integer "page_id"
    t.index ["page_id", "name"], name: "index_page_parts_on_page_id_and_name"
  end

  create_table "pages", force: :cascade do |t|
    t.string "title"
    t.string "slug", limit: 100
    t.string "breadcrumb", limit: 160
    t.string "class_name", limit: 25
    t.integer "status_id", default: 1, null: false
    t.integer "parent_id"
    t.integer "layout_id"
    t.integer "position"
    t.boolean "virtual", default: false, null: false
    t.integer "lock_version", default: 0
    t.text "allowed_children_cache"
    t.datetime "published_at"
    t.integer "created_by_id"
    t.integer "updated_by_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.index ["parent_id"], name: "index_pages_on_parent_id"
    t.index ["slug", "parent_id"], name: "index_pages_on_slug_and_parent_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "name"
  end
end
