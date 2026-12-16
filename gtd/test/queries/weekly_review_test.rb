require "test_helper"

class Appwork::Gtd::WeeklyReviewTest < ActiveSupport::TestCase
  setup do
    @ada = create(:person)
    @review = Appwork::Gtd::WeeklyReview.new(@ada)
  end

  test "gathers the inbox, stalled projects, stale waiting-fors and what is due this week" do
    inbox = create(:appwork_gtd_action, owner: @ada)
    stalled = create(:appwork_gtd_project, owner: @ada)
    stale = create(:appwork_gtd_action, owner: @ada, status: :waiting, waiting_for: "Bob")
    stale.update_column(:waiting_since, 10.days.ago)
    create(:appwork_gtd_action, owner: @ada, status: :waiting, waiting_for: "Sue") # fresh
    due = create(:appwork_gtd_action, owner: @ada, status: :next, due_on: Date.current + 2)
    create(:appwork_gtd_action, owner: @ada, status: :next, due_on: Date.current + 30)

    assert_equal [ inbox ], @review.inbox.to_a
    assert_equal [ stalled ], @review.stalled_projects.to_a
    assert_equal [ stale ], @review.stale_waiting.to_a
    assert_equal [ due ], @review.due.to_a
  end

  test "is overdue until reviewed, and again after the interval" do
    assert_predicate @review, :overdue?

    Appwork::Gtd::Review.create!(owner: @ada)

    refute_predicate @review, :overdue?

    Appwork::Gtd::Review.last.update!(completed_at: 8.days.ago)

    assert_predicate @review, :overdue?
  end
end
