# frozen_string_literal: true

RSpec.describe RailsContext::Models do
  describe "deal.rb" do
    subject(:model) { described_class.parse(fixture("app/models/deal.rb")) }

    it "extracts the class name" do
      expect(model.class_name).to eq("Deal")
    end

    it "extracts belongs_to associations" do
      names = model.associations.select { |a| a.macro == "belongs_to" }.map(&:name)
      expect(names).to eq(%w[workspace account contact stage])
    end

    it "extracts has_many options" do
      activities = model.associations.find { |a| a.name == "activities" }
      expect(activities.options["dependent"]).to eq("destroy")

      events = model.associations.find { |a| a.name == "domain_events" }
      expect(events.options["as"]).to eq("subject")
      expect(events.options["dependent"]).to eq("nullify")
    end
  end

  describe "user.rb" do
    subject(:model) { described_class.parse(fixture("app/models/user.rb")) }

    it "detects has_secure_password" do
      expect(model.has_secure_password).to be(true)
    end

    it "joins multi-line association declarations" do
      events = model.associations.find { |a| a.name == "domain_events" }
      expect(events.options["class_name"]).to eq("DomainEvent")
      expect(events.options["foreign_key"]).to eq("actor_id")
      expect(events.options["dependent"]).to eq("nullify")
    end

    it "extracts through associations" do
      workspaces = model.associations.find { |a| a.name == "workspaces" }
      expect(workspaces.options["through"]).to eq("workspace_memberships")
    end

    it "extracts all associations" do
      expect(model.associations.size).to eq(11)
    end

    it "extracts validations with their kinds" do
      email = model.validations.find { |name, _| name == "email_address" }
      expect(email.last).to contain_exactly("presence", "uniqueness", "format")

      password = model.validations.find { |name, _| name == "password" }
      expect(password.last).to eq(["password_strength"])
    end

    it "extracts scopes" do
      expect(model.scopes).to eq(%w[confirmed unconfirmed locked])
    end

    it "records the line count for the source pointer" do
      expect(model.line_count).to eq(fixture("app/models/user.rb").lines.count)
    end
  end
end
