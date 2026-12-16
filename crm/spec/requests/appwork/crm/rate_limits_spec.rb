require "rails_helper"

# Each create, the search box and converting a lead are rate limited (partitia-support's
# named limits). The dummy's cache store never counts, so its count is stubbed past the limit (controllers share the store).
RSpec.describe "crm's rate limits", type: :request do
  let(:yann) { create(:person, name: "Yann") }

  before { sign_in(yann) }

  def over_the_limit = allow(Appwork::Crm::ApplicationController.cache_store).to receive(:increment).and_return(10_000)

  it "registers its named limits" do
    expect(Partitia::Support::RateLimit.defaults).to include(:appwork_crm_create, :appwork_crm_search, :appwork_crm_convert)
  end

  it "answers 429 past them, and only on the limited actions" do
    lead = create(:appwork_crm_lead, status: :qualified)
    over_the_limit

    post "/crm/leads", params: { lead: { first_name: "A" } }
    expect(response).to have_http_status(:too_many_requests)
    post "/crm/contacts", params: { contact: { first_name: "A" } }
    expect(response).to have_http_status(:too_many_requests)
    get "/crm/search", params: { q: "a" }
    expect(response).to have_http_status(:too_many_requests)
    post "/crm/leads/#{lead.id}/convert"
    expect(response).to have_http_status(:too_many_requests)

    get "/crm/leads"
    expect(response).to have_http_status(:ok)
    expect(Appwork::Crm::Lead.count).to eq(1)
  end
end
