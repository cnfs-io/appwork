require "rails_helper"

# Capture is rate limited (partitia-support's named limit). The dummy's cache store never
# counts, so its count is stubbed past the limit (controllers share the store).
RSpec.describe "gtd's rate limit", type: :request do
  let(:ada) { create(:person, name: "Ada") }

  it "answers 429 to capture past it, and only to capture" do
    sign_in ada
    allow(Appwork::Gtd::ActionsController.cache_store).to receive(:increment).and_return(10_000)

    post "/gtd/actions", params: { gtd_action: { title: "Buy milk" } }
    expect(response).to have_http_status(:too_many_requests)
    expect(Appwork::Gtd::Action.count).to eq(0)

    get "/gtd/inbox"
    expect(response).to have_http_status(:ok)
  end
end
