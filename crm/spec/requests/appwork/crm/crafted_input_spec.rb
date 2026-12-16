require "rails_helper"

# Requests a form never sends: an answer, never a 500
RSpec.describe "crm and crafted input", type: :request do
  let(:yann) { create(:person, name: "Yann") }

  before { sign_in(yann) }

  it "refuses a deal whose contact or company doesn't exist (422)" do
    post "/crm/deals", params: { deal: { name: "X", amount: "1", contact_id: 999_999 } }
    expect(response).to have_http_status(:unprocessable_content)

    post "/crm/deals", params: { deal: { name: "X", amount: "1", company_id: 999_999 } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(Appwork::Crm::Deal.count).to eq(0)
  end

  it "refuses a contact whose company doesn't exist (422)" do
    post "/crm/contacts", params: { contact: { first_name: "A", company_id: 999_999 } }

    expect(response).to have_http_status(:unprocessable_content)
  end

  it "answers 400 to a scalar where a converted lead's deal goes" do
    lead = create(:appwork_crm_lead, status: :qualified)

    post "/crm/leads/#{lead.id}/convert", params: { deal: "oops" }

    expect(response).to have_http_status(:bad_request)
    expect(lead.reload).to be_qualified
  end

  it "answers 400 to a scalar task" do
    task = create(:appwork_crm_task, assignee: yann)

    patch "/crm/tasks/#{task.id}", params: { task: "oops" }

    expect(response).to have_http_status(:bad_request)
  end
end
