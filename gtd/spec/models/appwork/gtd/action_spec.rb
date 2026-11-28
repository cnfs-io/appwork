require "rails_helper"

RSpec.describe Appwork::Gtd::Action do
  let(:ada) { create(:person) }

  it "starts in the inbox" do
    expect(create(:appwork_gtd_action, owner: ada)).to be_inbox
  end

  it "stamps completed_at when done and waiting_since when waiting, and clears them after" do
    action = create(:appwork_gtd_action, owner: ada)

    action.update!(status: :waiting)
    expect(action.waiting_since).to be_present

    action.update!(status: :done)
    expect(action).to have_attributes(waiting_since: nil, completed_at: be_present)

    action.update!(status: :next)
    expect(action.completed_at).to be_nil
  end

  it "keeps deferred next actions out of next_up until their start day" do
    now = create(:appwork_gtd_action, owner: ada, status: :next)
    later = create(:appwork_gtd_action, owner: ada, status: :next, start_on: Date.current + 3)
    today = create(:appwork_gtd_action, owner: ada, status: :next, start_on: Date.current)

    expect(described_class.next_up).to contain_exactly(now, today)
    expect(described_class.deferred).to eq([ later ])
    expect(later).to be_deferred
  end

  it "refuses another owner's project or context" do
    other = create(:appwork_gtd_project)
    action = build(:appwork_gtd_action, owner: ada, project: other, context: create(:appwork_gtd_context))

    expect(action).not_to be_valid
    expect(action.errors.attribute_names).to contain_exactly(:project, :context)
  end

  it "is overdue past its due day, until done" do
    action = build(:appwork_gtd_action, owner: ada, status: :next, due_on: Date.current - 1)
    expect(action).to be_overdue

    action.status = :done
    expect(action).not_to be_overdue
  end
end
