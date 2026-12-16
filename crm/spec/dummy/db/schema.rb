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
  create_table "appwork_crm_activities", force: :cascade do |t|
    t.integer "author_id"
    t.string "author_type"
    t.text "body", null: false
    t.datetime "created_at", null: false
    t.integer "kind", default: 0, null: false
    t.datetime "occurred_at", null: false
    t.integer "subject_id", null: false
    t.string "subject_type", null: false
    t.datetime "updated_at", null: false
    t.index ["author_type", "author_id"], name: "index_appwork_crm_activities_on_author"
    t.index ["subject_type", "subject_id", "occurred_at"], name: "idx_on_subject_type_subject_id_occurred_at_06bd3302e8"
    t.index ["subject_type", "subject_id"], name: "index_appwork_crm_activities_on_subject"
  end

  create_table "appwork_crm_companies", force: :cascade do |t|
    t.text "address"
    t.datetime "created_at", null: false
    t.integer "creator_id"
    t.string "creator_type"
    t.string "industry"
    t.string "name", null: false
    t.text "notes"
    t.integer "owner_id"
    t.string "owner_type"
    t.string "phone"
    t.datetime "updated_at", null: false
    t.integer "updater_id"
    t.string "updater_type"
    t.string "website"
    t.index ["creator_type", "creator_id"], name: "index_appwork_crm_companies_on_creator"
    t.index ["name"], name: "index_appwork_crm_companies_on_name"
    t.index ["owner_type", "owner_id"], name: "index_appwork_crm_companies_on_owner"
    t.index ["updater_type", "updater_id"], name: "index_appwork_crm_companies_on_updater"
  end

  create_table "appwork_crm_contacts", force: :cascade do |t|
    t.integer "company_id"
    t.datetime "created_at", null: false
    t.integer "creator_id"
    t.string "creator_type"
    t.string "email"
    t.string "first_name", null: false
    t.string "last_name"
    t.string "lgat_referral_source"
    t.text "notes"
    t.integer "owner_id"
    t.string "owner_type"
    t.string "phone"
    t.string "title"
    t.datetime "updated_at", null: false
    t.integer "updater_id"
    t.string "updater_type"
    t.index ["company_id"], name: "index_appwork_crm_contacts_on_company_id"
    t.index ["creator_type", "creator_id"], name: "index_appwork_crm_contacts_on_creator"
    t.index ["email"], name: "index_appwork_crm_contacts_on_email", unique: true
    t.index ["last_name", "first_name"], name: "index_appwork_crm_contacts_on_last_name_and_first_name"
    t.index ["owner_type", "owner_id"], name: "index_appwork_crm_contacts_on_owner"
    t.index ["updater_type", "updater_id"], name: "index_appwork_crm_contacts_on_updater"
  end

  create_table "appwork_crm_deals", force: :cascade do |t|
    t.decimal "amount", precision: 12, scale: 2, default: "0.0", null: false
    t.datetime "closed_at"
    t.integer "company_id"
    t.integer "contact_id"
    t.datetime "created_at", null: false
    t.integer "creator_id"
    t.string "creator_type"
    t.date "expected_close_on"
    t.string "name", null: false
    t.text "notes"
    t.integer "owner_id"
    t.string "owner_type"
    t.integer "stage_id", null: false
    t.datetime "updated_at", null: false
    t.integer "updater_id"
    t.string "updater_type"
    t.index ["closed_at"], name: "index_appwork_crm_deals_on_closed_at"
    t.index ["company_id"], name: "index_appwork_crm_deals_on_company_id"
    t.index ["contact_id"], name: "index_appwork_crm_deals_on_contact_id"
    t.index ["creator_type", "creator_id"], name: "index_appwork_crm_deals_on_creator"
    t.index ["expected_close_on"], name: "index_appwork_crm_deals_on_expected_close_on"
    t.index ["owner_type", "owner_id"], name: "index_appwork_crm_deals_on_owner"
    t.index ["stage_id"], name: "index_appwork_crm_deals_on_stage_id"
    t.index ["updater_type", "updater_id"], name: "index_appwork_crm_deals_on_updater"
  end

  create_table "appwork_crm_leads", force: :cascade do |t|
    t.string "company_name"
    t.integer "contact_id"
    t.datetime "converted_at"
    t.datetime "created_at", null: false
    t.integer "creator_id"
    t.string "creator_type"
    t.integer "deal_id"
    t.string "email"
    t.string "first_name", null: false
    t.string "last_name"
    t.text "notes"
    t.integer "owner_id"
    t.string "owner_type"
    t.string "phone"
    t.string "source"
    t.integer "status", default: 0, null: false
    t.string "title"
    t.datetime "updated_at", null: false
    t.integer "updater_id"
    t.string "updater_type"
    t.index ["contact_id"], name: "index_appwork_crm_leads_on_contact_id"
    t.index ["creator_type", "creator_id"], name: "index_appwork_crm_leads_on_creator"
    t.index ["deal_id"], name: "index_appwork_crm_leads_on_deal_id"
    t.index ["owner_type", "owner_id"], name: "index_appwork_crm_leads_on_owner"
    t.index ["status"], name: "index_appwork_crm_leads_on_status"
    t.index ["updater_type", "updater_id"], name: "index_appwork_crm_leads_on_updater"
  end

  create_table "appwork_crm_stages", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "kind", default: 0, null: false
    t.string "name", null: false
    t.integer "position", null: false
    t.datetime "updated_at", null: false
    t.index "lower(name)", name: "index_appwork_crm_stages_on_lower_name", unique: true
    t.index ["position"], name: "index_appwork_crm_stages_on_position"
  end

  create_table "appwork_crm_tasks", force: :cascade do |t|
    t.integer "assignee_id"
    t.string "assignee_type"
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.integer "creator_id"
    t.string "creator_type"
    t.date "due_on"
    t.text "notes"
    t.integer "status", default: 0, null: false
    t.integer "subject_id"
    t.string "subject_type"
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.integer "updater_id"
    t.string "updater_type"
    t.index ["assignee_type", "assignee_id", "status", "due_on"], name: "index_appwork_crm_tasks_on_assignee_status_due"
    t.index ["creator_type", "creator_id"], name: "index_appwork_crm_tasks_on_creator"
    t.index ["subject_type", "subject_id"], name: "index_appwork_crm_tasks_on_subject"
    t.index ["updater_type", "updater_id"], name: "index_appwork_crm_tasks_on_updater"
  end

  create_table "enrollments", force: :cascade do |t|
    t.integer "contact_id", null: false
    t.datetime "created_at", null: false
    t.integer "deal_id"
    t.string "program", null: false
    t.datetime "updated_at", null: false
    t.index ["contact_id"], name: "index_enrollments_on_contact_id"
    t.index ["deal_id"], name: "index_enrollments_on_deal_id"
  end

  create_table "people", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.datetime "updated_at", null: false
  end

  add_foreign_key "appwork_crm_contacts", "appwork_crm_companies", column: "company_id"
  add_foreign_key "appwork_crm_deals", "appwork_crm_companies", column: "company_id"
  add_foreign_key "appwork_crm_deals", "appwork_crm_contacts", column: "contact_id"
  add_foreign_key "appwork_crm_deals", "appwork_crm_stages", column: "stage_id"
  add_foreign_key "appwork_crm_leads", "appwork_crm_contacts", column: "contact_id"
  add_foreign_key "appwork_crm_leads", "appwork_crm_deals", column: "deal_id"
  add_foreign_key "enrollments", "appwork_crm_contacts", column: "contact_id"
  add_foreign_key "enrollments", "appwork_crm_deals", column: "deal_id"
end
