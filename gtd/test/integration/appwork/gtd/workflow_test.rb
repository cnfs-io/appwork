require "test_helper"

class Appwork::Gtd::WorkflowTest < ActionDispatch::IntegrationTest
  setup do
    @ada = create(:person, name: "Ada")
    sign_in @ada
  end

  def page = Nokogiri::HTML(response.body)

  test "captures into the inbox, owned by the signed-in user" do
    post "/gtd/actions", params: { gtd_action: { title: "Buy milk" } }, headers: { "HTTP_REFERER" => "http://#{host}/gtd/inbox" }

    assert_redirected_to "/gtd/inbox"
    action = Appwork::Gtd::Action.last

    assert_equal [ "Buy milk", "inbox", @ada ], [ action.title, action.status, action.owner ]
  end

  test "says why a blank capture failed" do
    post "/gtd/actions", params: { gtd_action: { title: "" } }

    follow_redirect!

    assert_includes page.at("#alert").text, "Title can't be blank"
  end

  test "clarifies an item into a next action, then moves on to the next inbox item" do
    first = create(:appwork_gtd_action, owner: @ada, title: "First")
    second = create(:appwork_gtd_action, owner: @ada, title: "Second")
    context = create(:appwork_gtd_context, owner: @ada)

    post "/gtd/actions/#{second.id}/clarify", params: { as: "next", context_id: context.id }

    assert_equal [ "next", context ], [ second.reload.status, second.context ]
    assert_redirected_to "/gtd/actions/#{first.id}"
  end

  test "clarifies into a project, landing back on the empty inbox" do
    item = create(:appwork_gtd_action, owner: @ada, title: "Move house")

    post "/gtd/actions/#{item.id}/clarify", params: { as: "project" }

    assert_equal "Move house", Appwork::Gtd::Project.last.name
    assert_redirected_to "/gtd/inbox"
  end

  test "stays on the item with the reason when clarify fails" do
    item = create(:appwork_gtd_action, owner: @ada)

    post "/gtd/actions/#{item.id}/clarify", params: { as: "waiting", waiting_for: "" }

    assert_redirected_to "/gtd/actions/#{item.id}"
    follow_redirect!

    assert_includes page.at("#alert").text, "Say who you are waiting for"
  end

  test "completes and reopens an action" do
    action = create(:appwork_gtd_action, owner: @ada, status: :next)

    patch "/gtd/actions/#{action.id}/complete"

    assert_predicate action.reload, :done?

    patch "/gtd/actions/#{action.id}/reopen"

    assert_predicate action.reload, :next?
  end

  test "edits an action, 422 with the errors when invalid" do
    action = create(:appwork_gtd_action, owner: @ada, status: :next)

    patch "/gtd/actions/#{action.id}", params: { gtd_action: { title: "" } }

    assert_response :unprocessable_content
    assert_includes page.at("#form_errors").text, "Title can't be blank"

    patch "/gtd/actions/#{action.id}", params: { gtd_action: { title: "Renamed", due_on: "2030-05-01" } }

    assert_equal [ "Renamed", Date.new(2030, 5, 1) ], [ action.reload.title, action.due_on ]
  end

  test "adds a next action from a project's screen" do
    project = create(:appwork_gtd_project, owner: @ada)

    post "/gtd/actions", params: { gtd_action: { title: "Draft copy", status: "next", project_id: project.id } },
                         headers: { "HTTP_REFERER" => "http://#{host}/gtd/projects/#{project.id}" }

    added = project.actions.last

    assert_equal [ "Draft copy", "next" ], [ added.title, added.status ]
    assert_redirected_to "/gtd/projects/#{project.id}"
  end

  test "creates, renames, reorders and deletes contexts" do
    post "/gtd/contexts", params: { context: { name: "@home" } }
    post "/gtd/contexts", params: { context: { name: "@calls" } }
    home, calls = Appwork::Gtd::Context.order(:id).to_a

    assert_equal [ 1, 2 ], [ home.position, calls.position ]

    patch "/gtd/contexts/#{calls.id}", params: { context: { name: "@phone", position: 0 } }

    assert_equal %w[@phone @home], Appwork::Gtd::Context.owned_by(@ada).ordered.map(&:name)

    post "/gtd/contexts", params: { context: { name: "@HOME" } }
    follow_redirect!

    assert_includes page.at("#alert").text, "Name has already been taken"

    delete "/gtd/contexts/#{home.id}"

    refute Appwork::Gtd::Context.exists?(home.id)
  end

  test "marks the weekly review done" do
    post "/gtd/review", params: { review: { notes: "Good week" } }

    review = Appwork::Gtd::Review.last

    assert_equal [ "Good week", @ada ], [ review.notes, review.owner ]
    follow_redirect!

    assert_nil page.at("#review_due")
  end
end
