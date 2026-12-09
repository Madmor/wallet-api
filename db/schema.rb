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

ActiveRecord::Schema.define(version: 2026_12_09_000002) do

  # These are extensions that must be enabled in order to support this database
  enable_extension "plpgsql"

  create_table "sessions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "token_digest", null: false
    t.datetime "expires_at", null: false
    t.datetime "revoked_at"
    t.datetime "last_used_at"
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.index ["token_digest"], name: "index_sessions_on_token_digest", unique: true
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "sign_in_failures", force: :cascade do |t|
    t.string "throttle_key", null: false
    t.datetime "created_at", null: false
    t.index ["throttle_key", "created_at"], name: "index_sign_in_failures_on_throttle_key_and_created_at"
  end

  create_table "stocks", force: :cascade do |t|
    t.string "symbol", null: false
    t.string "name", null: false
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.index ["symbol"], name: "index_stocks_on_symbol", unique: true
  end

  create_table "team_memberships", force: :cascade do |t|
    t.bigint "team_id", null: false
    t.bigint "user_id", null: false
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.index ["team_id", "user_id"], name: "index_team_memberships_on_team_id_and_user_id", unique: true
    t.index ["team_id"], name: "index_team_memberships_on_team_id"
    t.index ["user_id"], name: "index_team_memberships_on_user_id"
  end

  create_table "teams", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
  end

  create_table "users", force: :cascade do |t|
    t.string "name", null: false
    t.string "email", null: false
    t.string "password_digest", null: false
    t.boolean "admin", default: false, null: false
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.index "lower((email)::text)", name: "index_users_on_lower_email", unique: true
  end

  create_table "wallet_transactions", force: :cascade do |t|
    t.string "type", null: false
    t.bigint "source_wallet_id"
    t.bigint "target_wallet_id"
    t.decimal "amount", precision: 20, scale: 2, null: false
    t.string "description"
    t.bigint "performed_by_id"
    t.datetime "created_at", null: false
    t.string "idempotency_key"
    t.index ["performed_by_id", "idempotency_key"], name: "index_wallet_transactions_on_performer_and_idempotency_key", unique: true, where: "(idempotency_key IS NOT NULL)"
    t.index ["performed_by_id"], name: "index_wallet_transactions_on_performed_by_id"
    t.index ["source_wallet_id"], name: "index_wallet_transactions_on_source_wallet_id"
    t.index ["target_wallet_id"], name: "index_wallet_transactions_on_target_wallet_id"
    t.check_constraint "(((type)::text = 'Transactions::Credit'::text) AND (source_wallet_id IS NULL) AND (target_wallet_id IS NOT NULL)) OR (((type)::text = 'Transactions::Debit'::text) AND (source_wallet_id IS NOT NULL) AND (target_wallet_id IS NULL)) OR (((type)::text = 'Transactions::Transfer'::text) AND (source_wallet_id IS NOT NULL) AND (target_wallet_id IS NOT NULL) AND (source_wallet_id <> target_wallet_id))", name: "wallet_transactions_wallets_match_type"
    t.check_constraint "amount > (0)::numeric", name: "wallet_transactions_amount_positive"
  end

  create_table "wallets", force: :cascade do |t|
    t.string "owner_type", null: false
    t.bigint "owner_id", null: false
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.index ["owner_type", "owner_id"], name: "index_wallets_on_owner_type_and_owner_id", unique: true
  end

  add_foreign_key "sessions", "users"
  add_foreign_key "team_memberships", "teams"
  add_foreign_key "team_memberships", "users"
  add_foreign_key "wallet_transactions", "users", column: "performed_by_id"
  add_foreign_key "wallet_transactions", "wallets", column: "source_wallet_id"
  add_foreign_key "wallet_transactions", "wallets", column: "target_wallet_id"
end
