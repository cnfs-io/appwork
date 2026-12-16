require "test_helper"

class Appwork::Gtd::ActionTest < ActiveSupport::TestCase
  Action = Appwork::Gtd::Action

  setup { @ada = create(:person) }

  test "starts in the inbox" do
    assert_predicate create(:appwork_gtd_action, owner: @ada), :inbox?
  end

  test "stamps completed_at when done and waiting_since when waiting, and clears them after" do
    action = create(:appwork_gtd_action, owner: @ada)

    action.update!(status: :waiting)

    assert_predicate action.waiting_since, :present?

    action.update!(status: :done)

    assert_nil action.waiting_since
    assert_predicate action.completed_at, :present?

    action.update!(status: :next)

    assert_nil action.completed_at
  end

  test "keeps deferred next actions out of next_up until their start day" do
    now = create(:appwork_gtd_action, owner: @ada, status: :next)
    later = create(:appwork_gtd_action, owner: @ada, status: :next, start_on: Date.current + 3)
    today = create(:appwork_gtd_action, owner: @ada, status: :next, start_on: Date.current)

    assert_same_members [ now, today ], Action.next_up
    assert_equal [ later ], Action.deferred.to_a
    assert_predicate later, :deferred?
  end

  test "refuses another owner's project or context" do
    other = create(:appwork_gtd_project)
    action = build(:appwork_gtd_action, owner: @ada, project: other, context: create(:appwork_gtd_context))

    refute_predicate action, :valid?
    assert_same_members %i[project context], action.errors.attribute_names
  end

  test "is overdue past its due day, until done" do
    action = build(:appwork_gtd_action, owner: @ada, status: :next, due_on: Date.current - 1)

    assert_predicate action, :overdue?

    action.status = :done

    refute_predicate action, :overdue?
  end
end
