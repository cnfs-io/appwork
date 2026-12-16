require "test_helper"

# Requests a form never sends: an answer, never a 500
class Appwork::Gtd::CraftedInputTest < ActionDispatch::IntegrationTest
  setup do
    @ada = create(:person, name: "Ada")
    sign_in @ada
  end

  test "answers 400 to a scalar review" do
    post "/gtd/review", params: { review: "oops" }

    assert_response :bad_request
    assert_equal 0, Appwork::Gtd::Review.count
  end

  test "refuses an action whose project or context doesn't exist" do
    post "/gtd/actions", params: { gtd_action: { title: "x", project_id: 999_999 } }

    assert_response :see_other
    assert_match(/Project must exist/, flash[:alert])

    action = create(:appwork_gtd_action, owner: @ada)
    patch "/gtd/actions/#{action.id}", params: { gtd_action: { context_id: 999_999 } }

    assert_response :unprocessable_content
    assert_nil action.reload.context_id
  end

  test "refuses clarifying into a project that doesn't exist" do
    action = create(:appwork_gtd_action, owner: @ada)

    post "/gtd/actions/#{action.id}/clarify", params: { as: "next", project_id: 999_999 }

    assert_match(/Project must exist/, flash[:alert])
    assert_predicate action.reload, :inbox?
  end
end
