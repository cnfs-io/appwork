require "rails_helper"

RSpec.describe Appwork::Gtd::Clarify do
  let(:ada) { create(:person) }
  let(:item) { create(:appwork_gtd_action, owner: ada, title: "Website", notes: "It is live") }

  it "makes a next action, in a context and project, deferred and due" do
    context = create(:appwork_gtd_context, owner: ada)
    project = create(:appwork_gtd_project, owner: ada)

    result = described_class.call(action: item, as: "next", context_id: context.id, project_id: project.id,
                                  start_on: "2030-01-02", due_on: "2030-01-09")

    expect(result).to be_success
    expect(item.reload).to have_attributes(status: "next", context: context, project: project,
                                           start_on: Date.new(2030, 1, 2), due_on: Date.new(2030, 1, 9))
  end

  it "makes a waiting-for, and needs to know whom for" do
    expect(described_class.call(action: item, as: "waiting", waiting_for: "")).not_to be_success

    expect(described_class.call(action: item, as: "waiting", waiting_for: "Bob")).to be_success
    expect(item.reload).to have_attributes(status: "waiting", waiting_for: "Bob")
  end

  it "keeps only what the outcome uses" do
    described_class.call(action: item, as: "someday", start_on: "2030-01-02", waiting_for: "Bob")

    expect(item.reload).to have_attributes(status: "someday", start_on: nil, waiting_for: nil)
  end

  it "turns the item into a project, its notes the outcome" do
    result = described_class.call(action: item, as: "project")

    expect(result.record).to have_attributes(name: "Website", outcome: "It is live", owner: ada, status: "active")
    expect(Appwork::Gtd::Action.exists?(item.id)).to be(false)
  end

  it "trashes it, or marks it done" do
    described_class.call(action: item, as: "done")
    expect(item.reload).to be_done

    described_class.call(action: item, as: "trash")
    expect(Appwork::Gtd::Action.exists?(item.id)).to be(false)
  end

  it "refuses an unknown outcome, or another owner's project" do
    expect(described_class.call(action: item, as: "frobnicate")).not_to be_success
    expect(described_class.call(action: item, as: "next", project_id: create(:appwork_gtd_project).id)).not_to be_success
    expect(item.reload).to be_inbox
  end
end
