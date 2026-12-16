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

ActiveRecord::Schema[8.1].define(version: 2026_12_16_000100) do
  create_table "appwork_gtd_actions", force: :cascade do |t|
    t.string "title", null: false
    t.text "notes"
    t.integer "status", default: 0, null: false
    t.integer "project_id"
    t.integer "context_id"
    t.string "waiting_for"
    t.datetime "waiting_since"
    t.date "start_on"
    t.date "due_on"
    t.datetime "completed_at"
    t.string "owner_type", null: false
    t.integer "owner_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["context_id"], name: "index_appwork_gtd_actions_on_context_id"
    t.index ["owner_type", "owner_id", "status"], name: "idx_on_owner_type_owner_id_status_6f3a2dc937"
    t.index ["owner_type", "owner_id"], name: "index_appwork_gtd_actions_on_owner"
    t.index ["project_id"], name: "index_appwork_gtd_actions_on_project_id"
  end

  create_table "appwork_gtd_contexts", force: :cascade do |t|
    t.string "name", null: false
    t.integer "position", default: 0, null: false
    t.string "owner_type", null: false
    t.integer "owner_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["owner_type", "owner_id", "name"], name: "index_appwork_gtd_contexts_on_owner_and_name", unique: true
    t.index ["owner_type", "owner_id"], name: "index_appwork_gtd_contexts_on_owner"
  end

  create_table "appwork_gtd_projects", force: :cascade do |t|
    t.string "name", null: false
    t.text "outcome"
    t.integer "status", default: 0, null: false
    t.datetime "completed_at"
    t.string "owner_type", null: false
    t.integer "owner_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["owner_type", "owner_id", "status"], name: "idx_on_owner_type_owner_id_status_bd2d8956e8"
    t.index ["owner_type", "owner_id"], name: "index_appwork_gtd_projects_on_owner"
  end

  create_table "appwork_gtd_reviews", force: :cascade do |t|
    t.text "notes"
    t.datetime "completed_at", null: false
    t.string "owner_type", null: false
    t.integer "owner_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["owner_type", "owner_id", "completed_at"], name: "index_appwork_gtd_reviews_on_owner_and_completed_at"
    t.index ["owner_type", "owner_id"], name: "index_appwork_gtd_reviews_on_owner"
  end

  create_table "people", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  add_foreign_key "appwork_gtd_actions", "appwork_gtd_contexts", column: "context_id"
  add_foreign_key "appwork_gtd_actions", "appwork_gtd_projects", column: "project_id"
end
