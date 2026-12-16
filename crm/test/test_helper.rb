require_relative "coverage"

ENV["RAILS_ENV"] = "test"
require_relative "dummy/config/environment"

# The tenanted run migrates its tenant's database itself (test/support/tenanted.rb)
ActiveRecord.maintain_test_schema = false if ENV["APPWORK_TENANTED"].present?
require "rails/test_help"
require "factory_bot_rails"

# Rails.root is test/dummy: FactoryBot reads the engine's published factories (paths["factories"],
# lib/appwork/crm/factories) and the dummy host's own (test/factories)
FactoryBot.definition_file_paths = Partitia::Support.factory_paths(Appwork::Crm::Engine) + [ File.expand_path("factories", __dir__) ]
FactoryBot.reload

Dir[File.expand_path("support/**/*.rb", __dir__)].sort.each { |f| require f }

module ActiveSupport
  class TestCase
    include FactoryBot::Syntax::Methods
    include CrmAssertions
    include CrmModeHelpers
    include CrmStageHelpers

    # The tenant's database isn't rolled back per test (test/support/tenanted.rb)
    self.use_transactional_tests = ENV["APPWORK_TENANTED"].blank?

    # Every test starts with the default pipeline, as a host does after appwork:crm:seed_stages
    setup { Appwork::Crm::Stage.seed_defaults! }
  end
end

module ActionDispatch
  class IntegrationTest
    include AuthenticationHelpers

    # Nokogiri's view of the last response
    def page = Nokogiri::HTML(response.body)
  end
end
