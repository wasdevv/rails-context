# frozen_string_literal: true

require "tmpdir"
require "fileutils"

RSpec.describe RailsContext::Report do
  subject(:report) { described_class.new(FIXTURE_APP) }

  describe "header" do
    it "shows app name, Rails version and gems" do
      output = report.render(["Deal"])
      expect(output).to include("# PipelineHq — Rails 8.1 · gems: pg, puma, solid_queue, bcrypt")
      expect(output).not_to include("rspec-rails", "brakeman")
    end
  end

  describe "model dossier" do
    let(:output) { report.render(["Deal"]) }

    it "renders columns with nullability, FK targets and index markers" do
      expect(output).to include("account_id:bigint! →accounts (idx)")
      expect(output).to include("title:string[160]")
      expect(output).to include("status:string (idx)")
    end

    it "collapses timestamps" do
      expect(output).to include("timestamps")
      expect(output).not_to include("created_at:datetime")
    end

    it "lists composite indexes" do
      expect(output).to include("indexes: [workspace_id+created_at], [workspace_id+stage_id]")
    end

    it "renders associations with relevant options" do
      expect(output).to include("belongs_to: workspace, account, contact, stage")
      expect(output).to include("activities (dependent: destroy)")
      expect(output).to include("domain_events (as: subject, dependent: nullify)")
    end

    it "renders the matching routes" do
      expect(output).to include("routes:")
      expect(output).to include("resources :deals")
    end

    it "points to the source files" do
      expect(output).to include("source: app/models/deal.rb (11 lines) · db/schema.rb")
    end
  end

  describe "User dossier" do
    let(:output) { report.render(["User"]) }

    it "marks unique and partial indexes" do
      expect(output).to include("email_address:string! (uniq)")
      expect(output).to include("confirmed_at:datetime (idx where (confirmed_at IS NULL))")
    end

    it "renders defaults and array columns" do
      expect(output).to include("failed_attempts:integer! =0")
      expect(output).to include("otp_backup_codes:string[]! =[]")
    end

    it "renders FK with explicit column" do
      expect(output).to include("current_workspace_id:bigint →workspaces")
    end

    it "renders has_secure_password, validations and scopes" do
      expect(output).to include("has_secure_password")
      expect(output).to include("email_address (presence, uniqueness, format)")
      expect(output).to include("scopes: confirmed, unconfirmed, locked")
    end
  end

  describe "input flexibility" do
    it "accepts lowercase and plural" do
      expect(report.render(["deals"])).to include("## Deal (deals)")
      expect(report.render(["deal"])).to include("## Deal (deals)")
    end

    it "handles multiple models in one call" do
      output = report.render(%w[Deal Stage])
      expect(output).to include("## Deal (deals)", "## Stage (stages)")
    end

    it "deduplicates args that resolve to the same table" do
      output = report.render(%w[Deal deals])
      expect(output.scan("## Deal (deals)").size).to eq(1)
    end
  end

  describe "overview mode (no args)" do
    let(:output) { report.render([]) }

    it "lists tables with column counts" do
      expect(output).to include("deals (11 cols)", "users (13 cols)")
    end

    it "lists top-level routes" do
      expect(output).to include('root "home#show"')
    end
  end

  describe "unknown model" do
    it "suggests what exists instead of failing" do
      output = report.render(["Widget"])
      expect(output).to include("not found")
      expect(output).to include("accounts, deals, stages, users")
    end
  end

  describe "degraded mode without db/schema.rb" do
    it "still renders model info and warns" do
      Dir.mktmpdir do |dir|
        FileUtils.mkdir_p(File.join(dir, "config"))
        FileUtils.mkdir_p(File.join(dir, "app", "models"))
        FileUtils.cp(File.join(FIXTURE_APP, "config", "application.rb"), File.join(dir, "config"))
        FileUtils.cp(File.join(FIXTURE_APP, "app", "models", "deal.rb"), File.join(dir, "app", "models"))

        output = described_class.new(dir).render(["Deal"])
        expect(output).to include("db/schema.rb not found")
        expect(output).to include("belongs_to: workspace, account, contact, stage")
      end
    end
  end

  describe ".truncate" do
    it "caps output at MAX_BYTES with an honest notice" do
      big = "x" * 10_000
      out = described_class.truncate(big)
      expect(out.bytesize).to be <= described_class::MAX_BYTES + 120
      expect(out).to include("truncated")
    end

    it "leaves small output untouched" do
      expect(described_class.truncate("small")).to eq("small")
    end
  end
end
