require "rails_helper"

RSpec.describe Appwork::Gtd::WeeklyReview do
  let(:ada) { create(:person) }
  subject(:review) { described_class.new(ada) }

  it "gathers the inbox, stalled projects, stale waiting-fors and what is due this week" do
    inbox = create(:appwork_gtd_action, owner: ada)
    stalled = create(:appwork_gtd_project, owner: ada)
    stale = create(:appwork_gtd_action, owner: ada, status: :waiting, waiting_for: "Bob")
    stale.update_column(:waiting_since, 10.days.ago)
    create(:appwork_gtd_action, owner: ada, status: :waiting, waiting_for: "Sue") # fresh
    due = create(:appwork_gtd_action, owner: ada, status: :next, due_on: Date.current + 2)
    create(:appwork_gtd_action, owner: ada, status: :next, due_on: Date.current + 30)

    expect(review.inbox).to eq([ inbox ])
    expect(review.stalled_projects).to eq([ stalled ])
    expect(review.stale_waiting).to eq([ stale ])
    expect(review.due).to eq([ due ])
  end

  it "is overdue until reviewed, and again after the interval" do
    expect(review).to be_overdue

    Appwork::Gtd::Review.create!(owner: ada)
    expect(review).not_to be_overdue

    Appwork::Gtd::Review.last.update!(completed_at: 8.days.ago)
    expect(review).to be_overdue
  end
end
