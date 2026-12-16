require "test_helper"

# gtd's events (Rails.event, after commit): what a host reacts to, never titles or notes
class Appwork::Gtd::EventsTest < ActiveSupport::TestCase
  setup { @ada = create(:person) }

  test "an item captured into the inbox: gtd.action.captured, its id only" do
    event = assert_event_reported("gtd.action.captured") { create(:appwork_gtd_action, owner: @ada, title: "Call the bank") }

    assert_equal [ :id ], event[:payload].keys
  end

  test "an action made straight into a status is not captured" do
    assert_no_event_reported("gtd.action.captured") { create(:appwork_gtd_action, owner: @ada, status: :next) }
  end

  test "an action done: gtd.action.completed, once" do
    action = create(:appwork_gtd_action, owner: @ada, status: :next)

    assert_event_reported("gtd.action.completed", payload: { id: action.id }) { action.update!(status: :done) }
    assert_no_event_reported("gtd.action.completed") { action.update!(notes: "paid") }
  end

  test "clarified: gtd.action.clarified with the outcome" do
    action = create(:appwork_gtd_action, owner: @ada)

    assert_event_reported("gtd.action.clarified", payload: { id: action.id, outcome: "someday" }) do
      Appwork::Gtd::Clarify.call(action: action, as: "someday")
    end
  end

  test "clarified into a project: the project is created from the action, and named in the event" do
    action = create(:appwork_gtd_action, owner: @ada, title: "Website")
    result = nil

    event = nil

    assert_event_reported("gtd.project.created", payload: { from_action: true }) do
      event = assert_event_reported("gtd.action.clarified", payload: { id: action.id, outcome: "project" }) do
        result = Appwork::Gtd::Clarify.call(action: action, as: "project")
      end
    end
    assert_equal result.record.id, event[:payload][:project_id]
  end

  test "a failed clarification announces nothing" do
    action = create(:appwork_gtd_action, owner: @ada)

    assert_no_event_reported("gtd.action.clarified") { Appwork::Gtd::Clarify.call(action: action, as: "waiting") }
  end

  test "a project made on its own, then done: gtd.project.created (not from an action), gtd.project.completed" do
    project = nil
    event = assert_event_reported("gtd.project.created") { project = create(:appwork_gtd_project, owner: @ada) }

    assert_equal({ id: project.id, from_action: false }, event[:payload])
    assert_event_reported("gtd.project.completed", payload: { id: project.id }) { project.update!(status: :done) }
  end

  test "a weekly review done: gtd.review.completed" do
    assert_event_reported("gtd.review.completed") { Appwork::Gtd::Review.create!(owner: @ada) }
  end
end
