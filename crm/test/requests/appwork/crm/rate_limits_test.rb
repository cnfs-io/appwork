require "test_helper"

# Each create, the search box and converting a lead are rate limited (partitia-support's
# named limits). The dummy's cache store never counts, so its count is stubbed past the
# limit (controllers share the store).
class Appwork::Crm::RateLimitsTest < ActionDispatch::IntegrationTest
  setup { sign_in create(:person, name: "Yann") }

  teardown do
    store = Appwork::Crm::ApplicationController.cache_store
    store.singleton_class.remove_method(:increment) if store.singleton_methods.include?(:increment)
  end

  def over_the_limit = Appwork::Crm::ApplicationController.cache_store.define_singleton_method(:increment) { |*, **| 10_000 }

  test "registers its named limits" do
    %i[appwork_crm_create appwork_crm_search appwork_crm_convert].each { assert_includes Partitia::Support::RateLimit.defaults, it }
  end

  test "answers 429 past them, and only on the limited actions" do
    lead = create(:appwork_crm_lead, status: :qualified)
    over_the_limit

    post "/crm/leads", params: { lead: { first_name: "A" } }

    assert_response :too_many_requests
    post "/crm/contacts", params: { contact: { first_name: "A" } }

    assert_response :too_many_requests
    get "/crm/search", params: { q: "a" }

    assert_response :too_many_requests
    post "/crm/leads/#{lead.id}/convert"

    assert_response :too_many_requests

    get "/crm/leads"

    assert_response :ok
    assert_equal 1, Appwork::Crm::Lead.count
  end
end
