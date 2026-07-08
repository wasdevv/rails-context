# frozen_string_literal: true

require "open3"
require "tmpdir"

RSpec.describe "bin/ctx" do
  BIN = File.expand_path("../../bin/ctx", __dir__)

  def run_ctx(*args, dir:)
    Open3.capture3("ruby", BIN, *args, chdir: dir)
  end

  it "prints a dossier for the requested model" do
    stdout, _stderr, status = run_ctx("Deal", dir: FIXTURE_APP)
    expect(status.exitstatus).to eq(0)
    expect(stdout).to include("## Deal (deals)")
    expect(stdout).to include("account_id:bigint! →accounts (idx)")
  end

  it "prints the overview with no args" do
    stdout, _stderr, status = run_ctx(dir: FIXTURE_APP)
    expect(status.exitstatus).to eq(0)
    expect(stdout).to include("tables:")
  end

  it "degrades to one line outside a Rails project" do
    Dir.mktmpdir do |dir|
      stdout, _stderr, status = run_ctx("Deal", dir: dir)
      expect(status.exitstatus).to eq(0)
      expect(stdout.lines.count).to eq(1)
      expect(stdout).to include("not a Rails project")
    end
  end

  it "suggests alternatives for unknown models without failing" do
    stdout, _stderr, status = run_ctx("Widget", dir: FIXTURE_APP)
    expect(status.exitstatus).to eq(0)
    expect(stdout).to include("not found")
  end
end
