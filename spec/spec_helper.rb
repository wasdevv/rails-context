require_relative "../lib/rails_context"

RSpec.configure do |config|
  config.expect_with :rspec do |expectations|
    expectations.include_chain_clauses_in_custom_matcher_descriptions = true
  end

  config.mock_with :rspec do |mocks|
    mocks.verify_partial_doubles = true
  end

  config.disable_monkey_patching!
  config.order = :random
  Kernel.srand config.seed
end

FIXTURE_APP = File.expand_path("fixtures/app", __dir__)

def fixture(relative)
  File.read(File.join(FIXTURE_APP, relative))
end
