require "rails_helper"

# Requests a form never sends: an answer, never a 500
RSpec.describe "gtd and crafted input", type: :request do
  let(:ada) { create(:person, name: "Ada") }

  before { sign_in(ada) }

  it "answers 400 to a scalar review" do
    post "/gtd/review", params: { review: "oops" }

    expect(response).to have_http_status(:bad_request)
    expect(Appwork::Gtd::Review.count).to eq(0)
  end

  it "refuses an action whose project or context doesn't exist" do
    post "/gtd/actions", params: { gtd_action: { title: "x", project_id: 999_999 } }
    expect(response).to have_http_status(:see_other)
    expect(flash[:alert]).to match(/Project must exist/)

    action = create(:appwork_gtd_action, owner: ada)
    patch "/gtd/actions/#{action.id}", params: { gtd_action: { context_id: 999_999 } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(action.reload.context_id).to be_nil
  end

  it "refuses clarifying into a project that doesn't exist" do
    action = create(:appwork_gtd_action, owner: ada)

    post "/gtd/actions/#{action.id}/clarify", params: { as: "next", project_id: 999_999 }

    expect(flash[:alert]).to match(/Project must exist/)
    expect(action.reload).to be_inbox
  end
end
