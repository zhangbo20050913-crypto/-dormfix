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

ActiveRecord::Schema[8.1].define(version: 2026_12_21_185125) do
  create_table "repair_requests", force: :cascade do |t|
    t.integer "requester_id", null: false
    t.integer "assignee_id"
    t.string "title", null: false
    t.string "room", null: false
    t.integer "category", default: 4, null: false
    t.text "description", null: false
    t.integer "priority", default: 1, null: false
    t.integer "status", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["assignee_id"], name: "index_repair_requests_on_assignee_id"
    t.index ["created_at", "id"], name: "index_repair_requests_created_id"
    t.index ["created_at"], name: "index_repair_requests_on_created_at"
    t.index ["priority", "created_at", "id"], name: "index_repair_requests_priority_created_id"
    t.index ["requester_id"], name: "index_repair_requests_on_requester_id"
    t.index ["status", "created_at", "id"], name: "index_repair_requests_status_created_id"
    t.index ["status", "priority"], name: "index_repair_requests_on_status_and_priority"
    t.check_constraint "category IN (0, 1, 2, 3, 4)", name: "repair_requests_category_check"
    t.check_constraint "priority IN (0, 1, 2)", name: "repair_requests_priority_check"
    t.check_constraint "status IN (0, 1, 2, 3)", name: "repair_requests_status_check"
  end

  create_table "repair_updates", force: :cascade do |t|
    t.integer "repair_request_id", null: false
    t.integer "author_id", null: false
    t.text "body", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["author_id", "created_at", "id"], name: "index_repair_updates_author_created_id"
    t.index ["author_id"], name: "index_repair_updates_on_author_id"
    t.index ["created_at", "id"], name: "index_repair_updates_created_id"
    t.index ["repair_request_id", "created_at"], name: "index_repair_updates_on_repair_request_id_and_created_at"
    t.index ["repair_request_id"], name: "index_repair_updates_on_repair_request_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "name", null: false
    t.string "email", null: false
    t.integer "role", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "lower(email)", name: "index_users_on_lower_email", unique: true
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["role"], name: "index_users_on_role"
    t.check_constraint "role IN (0, 1)", name: "users_role_check"
  end

  add_foreign_key "repair_requests", "users", column: "assignee_id", on_delete: :nullify
  add_foreign_key "repair_requests", "users", column: "requester_id", on_delete: :restrict
  add_foreign_key "repair_updates", "repair_requests", on_delete: :cascade
  add_foreign_key "repair_updates", "users", column: "author_id", on_delete: :restrict
end
