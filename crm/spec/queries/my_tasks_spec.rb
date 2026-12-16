require "rails_helper"

RSpec.describe Appwork::Crm::MyTasks do
  let(:yann) { create(:person, name: "Yann") }
  let(:today) { Date.new(2026, 12, 15) }

  it "groups one person's open tasks overdue, today, upcoming and no date, soonest first" do
    older = create(:appwork_crm_task, title: "Older", due_on: today - 3, assignee: yann)
    late = create(:appwork_crm_task, title: "Late", due_on: today - 1, assignee: yann)
    now = create(:appwork_crm_task, title: "Now", due_on: today, assignee: yann)
    soon = create(:appwork_crm_task, title: "Soon", due_on: today + 2, assignee: yann)
    whenever = create(:appwork_crm_task, title: "Whenever", assignee: yann)
    create(:appwork_crm_task, title: "Done", due_on: today - 1, assignee: yann, status: :done)
    create(:appwork_crm_task, title: "Not mine", due_on: today - 1, assignee: create(:person))

    my_tasks = described_class.new(assignee: yann, today: today)

    expect(my_tasks.groups).to eq(overdue: [ older, late ], today: [ now ], upcoming: [ soon ], undated: [ whenever ])
    expect(my_tasks.overdue_count).to eq(2)
    expect(my_tasks.done.map(&:title)).to eq([ "Done" ])
  end
end
