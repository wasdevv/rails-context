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

ActiveRecord::Schema[8.1].define(version: 2026_06_27_011545) do

  create_table "accounts", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "industry"
    t.string "name", limit: 120
    t.text "notes"
    t.datetime "updated_at", null: false
    t.string "website"
    t.bigint "workspace_id", null: false
    t.index ["name"], name: "index_accounts_on_name"
    t.index ["workspace_id", "created_at"], name: "idx_accounts_workspace_created_at", order: { created_at: :desc }
  end

  create_table "deals", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.integer "amount_cents"
    t.bigint "contact_id", null: false
    t.datetime "created_at", null: false
    t.string "currency"
    t.date "expected_close_on"
    t.bigint "stage_id", null: false
    t.string "status"
    t.string "title", limit: 160
    t.datetime "updated_at", null: false
    t.bigint "workspace_id", null: false
    t.index ["account_id"], name: "index_deals_on_account_id"
    t.index ["contact_id"], name: "index_deals_on_contact_id"
    t.index ["stage_id"], name: "index_deals_on_stage_id"
    t.index ["status"], name: "index_deals_on_status"
    t.index ["workspace_id", "created_at"], name: "idx_deals_workspace_created_at", order: { created_at: :desc }
    t.index ["workspace_id", "stage_id"], name: "idx_deals_workspace_stage"
  end

  create_table "stages", force: :cascade do |t|
    t.string "color"
    t.datetime "created_at", null: false
    t.string "name", limit: 60
    t.integer "position"
    t.datetime "updated_at", null: false
    t.bigint "workspace_id", null: false
    t.index ["position"], name: "index_stages_on_position"
    t.index ["workspace_id", "position"], name: "idx_stages_workspace_position_unique", unique: true
  end

  create_table "users", force: :cascade do |t|
    t.datetime "confirmation_sent_at"
    t.datetime "confirmed_at"
    t.datetime "created_at", null: false
    t.bigint "current_workspace_id"
    t.string "email_address", null: false
    t.integer "failed_attempts", default: 0, null: false
    t.datetime "locked_at"
    t.string "name"
    t.string "otp_backup_codes", default: [], null: false, array: true
    t.datetime "otp_enabled_at"
    t.string "otp_secret"
    t.string "password_digest", null: false
    t.datetime "updated_at", null: false
    t.index ["confirmed_at"], name: "idx_users_unconfirmed", where: "(confirmed_at IS NULL)"
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
    t.index ["locked_at"], name: "idx_users_locked", where: "(locked_at IS NOT NULL)"
  end

  add_foreign_key "accounts", "workspaces", on_delete: :cascade
  add_foreign_key "activities", "deals"
  add_foreign_key "auth_events", "users"
  add_foreign_key "contacts", "accounts"
  add_foreign_key "conversation_participants", "users", on_delete: :cascade
  add_foreign_key "deals", "accounts"
  add_foreign_key "deals", "contacts"
  add_foreign_key "deals", "stages"
  add_foreign_key "deals", "workspaces", on_delete: :cascade
  add_foreign_key "domain_events", "users", column: "actor_id", on_delete: :nullify
  add_foreign_key "messages", "users", column: "sender_id", on_delete: :nullify
  add_foreign_key "sessions", "users"
  add_foreign_key "stages", "workspaces", on_delete: :cascade
  add_foreign_key "user_dashboard_preferences", "users", on_delete: :cascade
  add_foreign_key "users", "workspaces", column: "current_workspace_id", on_delete: :nullify
  add_foreign_key "workspace_memberships", "users", on_delete: :cascade
  add_foreign_key "workspaces", "users", column: "owner_id", on_delete: :restrict
end
