require "rails_helper"

RSpec.describe Appwork::Gtd::Project do
  let(:ada) { create(:person) }

  it "is stalled when active with no next action to do now" do
    project = create(:appwork_gtd_project, owner: ada)
    expect(project).to be_stalled
    expect(described_class.stalled).to eq([ project ])

    create(:appwork_gtd_action, owner: ada, project: project, status: :next, start_on: Date.current + 2)
    expect(project.reload).to be_stalled # deferred does not count

    create(:appwork_gtd_action, owner: ada, project: project, status: :next)
    expect(project.reload).not_to be_stalled
    expect(described_class.stalled).to be_empty
  end

  it "is never stalled when someday or done" do
    expect(create(:appwork_gtd_project, owner: ada, status: :someday)).not_to be_stalled
  end

  it "stamps completed_at when done" do
    project = create(:appwork_gtd_project, owner: ada)
    project.update!(status: :done)

    expect(project.completed_at).to be_present
  end

  it "keeps its actions, done ones included, when it is deleted" do
    project = create(:appwork_gtd_project)
    done = create(:appwork_gtd_action, owner: project.owner, project: project, status: :done)
    open = create(:appwork_gtd_action, owner: project.owner, project: project, status: :next)

    project.destroy!

    expect([ done.reload, open.reload ].map(&:project_id)).to eq([ nil, nil ])
  end
end
