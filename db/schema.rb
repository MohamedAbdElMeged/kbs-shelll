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

ActiveRecord::Schema[8.1].define(version: 2026_12_20_180048) do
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

  create_table "conclusions", force: :cascade do |t|
    t.integer "rule_id", null: false
    t.string "kind"
    t.string "field_key"
    t.string "value"
    t.text "text"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["rule_id"], name: "index_conclusions_on_rule_id"
  end

  create_table "conditions", force: :cascade do |t|
    t.integer "rule_id", null: false
    t.string "field_key"
    t.string "operator"
    t.string "value"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["rule_id"], name: "index_conditions_on_rule_id"
  end

  create_table "consultations", force: :cascade do |t|
    t.integer "problem_type_id", null: false
    t.json "inputs"
    t.json "result"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "status"
    t.string "title"
    t.string "expert_verdict"
    t.text "expert_decision"
    t.text "expert_note"
    t.datetime "validated_at"
    t.index ["problem_type_id"], name: "index_consultations_on_problem_type_id"
  end

  create_table "documents", force: :cascade do |t|
    t.integer "organization_id", null: false
    t.string "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "filename"
    t.json "summary"
    t.json "errors_list"
    t.index ["organization_id"], name: "index_documents_on_organization_id"
  end

  create_table "facts", force: :cascade do |t|
    t.integer "organization_id", null: false
    t.string "subject"
    t.string "relation"
    t.string "object"
    t.string "source"
    t.string "status"
    t.integer "document_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["document_id"], name: "index_facts_on_document_id"
    t.index ["organization_id"], name: "index_facts_on_organization_id"
  end

  create_table "fields", force: :cascade do |t|
    t.integer "problem_type_id", null: false
    t.string "key"
    t.string "label"
    t.string "data_type"
    t.text "options"
    t.boolean "required"
    t.boolean "derived"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["problem_type_id"], name: "index_fields_on_problem_type_id"
  end

  create_table "organizations", force: :cascade do |t|
    t.string "name"
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "problem_types", force: :cascade do |t|
    t.integer "organization_id", null: false
    t.string "name"
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["organization_id"], name: "index_problem_types_on_organization_id"
  end

  create_table "rules", force: :cascade do |t|
    t.integer "problem_type_id", null: false
    t.string "code"
    t.text "description"
    t.string "source"
    t.string "status"
    t.integer "document_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["document_id"], name: "index_rules_on_document_id"
    t.index ["problem_type_id"], name: "index_rules_on_problem_type_id"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "conclusions", "rules"
  add_foreign_key "conditions", "rules"
  add_foreign_key "consultations", "problem_types"
  add_foreign_key "documents", "organizations"
  add_foreign_key "facts", "documents"
  add_foreign_key "facts", "organizations"
  add_foreign_key "fields", "problem_types"
  add_foreign_key "problem_types", "organizations"
  add_foreign_key "rules", "documents"
  add_foreign_key "rules", "problem_types"
end
