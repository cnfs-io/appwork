require_relative "coverage"

ENV["RAILS_ENV"] = "test"
require_relative "dummy/config/environment"
# The tenanted run migrates its tenant's database itself (test/support/tenanted.rb)
ActiveRecord.maintain_test_schema = false if ENV["APPWORK_TENANTED"].present?
require "rails/test_help"
require "minitest/mock"
require "factory_bot_rails"
# Turbo includes it only once Action Cable loads, which may be after the tests that name it
require "turbo/broadcastable/test_helper"

# Rails.root is test/dummy: FactoryBot reads the engine's published factories (paths["factories"],
# lib/appwork/chatter/factories) and the dummy host's own (test/factories)
FactoryBot.definition_file_paths = Partitia::Support.factory_paths(Appwork::Chatter::Engine) + [ File.expand_path("factories", __dir__) ]
FactoryBot.reload

Dir[File.expand_path("support/**/*.rb", __dir__)].sort.each { |file| require file }

class ActiveSupport::TestCase
  include FactoryBot::Syntax::Methods

  # The tenanted run empties its tenant after each test instead (test/support/tenanted.rb)
  self.use_transactional_tests = ENV["APPWORK_TENANTED"].blank?

  # The same members, in any order (RSpec's contain_exactly)
  def assert_same_members(expected, actual, message = nil)
    assert_equal expected.tally, actual.to_a.tally, message
  end
end
