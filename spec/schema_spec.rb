# frozen_string_literal: true

RSpec.describe RailsContext::Schema do
  subject(:schema) { described_class.parse(fixture("db/schema.rb")) }

  it "extracts the Rails version from the header" do
    expect(schema.rails_version).to eq("8.1")
  end

  it "finds every table" do
    expect(schema.tables.keys).to contain_exactly("accounts", "deals", "stages", "users")
  end

  describe "columns" do
    it "parses type, null and FK-ish columns on deals" do
      account_id = schema.tables["deals"].columns.find { |c| c.name == "account_id" }
      expect(account_id.type).to eq("bigint")
      expect(account_id.null_false).to be(true)
    end

    it "parses limit" do
      title = schema.tables["deals"].columns.find { |c| c.name == "title" }
      expect(title.limit).to eq(160)
    end

    it "parses defaults" do
      failed = schema.tables["users"].columns.find { |c| c.name == "failed_attempts" }
      expect(failed.default).to eq("0")
      expect(failed.null_false).to be(true)
    end

    it "parses array columns" do
      codes = schema.tables["users"].columns.find { |c| c.name == "otp_backup_codes" }
      expect(codes.array).to be(true)
      expect(codes.default).to eq("[]")
    end

    it "captures all deal columns" do
      expect(schema.tables["deals"].columns.map(&:name)).to contain_exactly(
        "account_id", "amount_cents", "contact_id", "created_at", "currency",
        "expected_close_on", "stage_id", "status", "title", "updated_at", "workspace_id"
      )
    end
  end

  describe "indexes" do
    it "marks unique indexes" do
      email_idx = schema.tables["users"].indexes.find { |i| i.columns == ["email_address"] }
      expect(email_idx.unique).to be(true)
    end

    it "captures partial index conditions" do
      partial = schema.tables["users"].indexes.find { |i| i.columns == ["confirmed_at"] }
      expect(partial.where).to eq("(confirmed_at IS NULL)")
    end

    it "captures composite indexes" do
      composite = schema.tables["deals"].indexes.find { |i| i.columns == %w[workspace_id stage_id] }
      expect(composite).not_to be_nil
      expect(composite.unique).to be(false)
    end

    it "captures unique composite indexes on stages" do
      composite = schema.tables["stages"].indexes.find { |i| i.columns == %w[workspace_id position] }
      expect(composite.unique).to be(true)
    end
  end

  describe "foreign keys" do
    it "parses them all" do
      expect(schema.foreign_keys.size).to eq(17)
    end

    it "derives the column when implicit" do
      fk = schema.foreign_keys.find { |f| f.from_table == "deals" && f.to_table == "accounts" }
      expect(fk.column).to eq("account_id")
    end

    it "honours explicit column and on_delete" do
      fk = schema.foreign_keys.find { |f| f.from_table == "users" && f.to_table == "workspaces" }
      expect(fk.column).to eq("current_workspace_id")
      expect(fk.on_delete).to eq("nullify")
    end
  end
end
