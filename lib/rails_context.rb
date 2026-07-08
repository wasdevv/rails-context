# frozen_string_literal: true

require_relative "rails_context/inflector"
require_relative "rails_context/schema"
require_relative "rails_context/models"
require_relative "rails_context/routes"
require_relative "rails_context/report"

module RailsContext
  VERSION = "0.1.0"

  def self.run(args, root)
    unless File.exist?(File.join(root, "config", "application.rb"))
      return "rails-context: not a Rails project (no config/application.rb in #{root})"
    end

    Report.new(root).render(args)
  end
end
