require "test_helper"

# Requests a form never sends: an answer, never a 500
class Appwork::Crm::CraftedInputTest < ActionDispatch::IntegrationTest
  setup do
    @yann = create(:person, name: "Yann")
    sign_in @yann
  end

  test "refuses a deal whose contact or company doesn't exist (422)" do
    post "/crm/deals", params: { deal: { name: "X", amount: "1", contact_id: 999_999 } }

    assert_response :unprocessable_content

    post "/crm/deals", params: { deal: { name: "X", amount: "1", company_id: 999_999 } }

    assert_response :unprocessable_content
    assert_equal 0, Appwork::Crm::Deal.count
  end

  test "refuses a contact whose company doesn't exist (422)" do
    post "/crm/contacts", params: { contact: { first_name: "A", company_id: 999_999 } }

    assert_response :unprocessable_content
  end

  test "answers 400 to a scalar where a converted lead's deal goes" do
    lead = create(:appwork_crm_lead, status: :qualified)

    post "/crm/leads/#{lead.id}/convert", params: { deal: "oops" }

    assert_response :bad_request
    assert_predicate lead.reload, :qualified?
  end

  test "answers 400 to a scalar task" do
    task = create(:appwork_crm_task, assignee: @yann)

    patch "/crm/tasks/#{task.id}", params: { task: "oops" }

    assert_response :bad_request
  end
end
