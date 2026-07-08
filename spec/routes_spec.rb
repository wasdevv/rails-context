# frozen_string_literal: true

RSpec.describe RailsContext::Routes do
  let(:routes) { fixture("config/routes.rb") }

  describe ".filter" do
    it "returns lines mentioning the resource" do
      lines = described_class.filter(routes, ["deal"]).map(&:strip)
      expect(lines).to eq(["resources :deals"])
    end

    it "does not leak unrelated resources" do
      lines = described_class.filter(routes, ["deal"]).join("\n")
      expect(lines).not_to include("contacts", "workspaces")
    end

    it "emits ancestor do-blocks for nested routes" do
      lines = described_class.filter(routes, ["message"]).map(&:strip)
      expect(lines).to eq(
        [
          "resources :conversations, only: %i[index show new create] do",
          "resources :messages, only: :create"
        ]
      )
    end

    it "does not match substrings of longer identifiers" do
      lines = described_class.filter(routes, ["workspace"]).map(&:strip)
      expect(lines).to eq(["resources :workspaces, only: %i[new create show edit update] do"])
    end

    it "matches nested resources under their parent" do
      lines = described_class.filter(routes, ["membership"]).map(&:strip)
      expect(lines).to eq(
        [
          "resources :workspaces, only: %i[new create show edit update] do",
          'resources :memberships, only: %i[index], controller: "workspace_memberships"'
        ]
      )
    end
  end

  describe ".top_level" do
    it "lists only top-level entries" do
      top = described_class.top_level(routes)
      expect(top).to include('root "home#show"', "resources :deals")
      expect(top).not_to include("resources :messages, only: :create")
      expect(top.grep(/^end$/)).to be_empty
    end
  end
end
