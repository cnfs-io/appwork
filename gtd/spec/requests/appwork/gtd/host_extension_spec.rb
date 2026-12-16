require "rails_helper"

# gtd under a host that extends it (support D9): Action and Project are extension points; the
# dummy's ProjectExtension keeps a pinned project, and gtd says why instead of a 500
RSpec.describe "Appwork::Gtd under a host's extension", type: :request do
  let(:ada) { create(:person, name: "Ada") }

  before { sign_in ada }

  it "declares Action and Project as extension points, Project carrying the host's module" do
    expect(Appwork::Gtd::Action.extension_point?).to be(true)
    expect(Appwork::Gtd::Project.extension_point?).to be(true)
    expect(Appwork::Gtd::Project.include?(ProjectExtension)).to be(true)
    expect(Partitia::Support::Extensions.verify!).to be(true)
  end

  it "flashes a refused delete and keeps the project" do
    project = create(:appwork_gtd_project, owner: ada, name: "Pinned: taxes")

    delete "/gtd/projects/#{project.id}"

    expect(response).to redirect_to("/gtd/projects/#{project.id}")
    expect(flash[:alert]).to eq("“Pinned: taxes” wasn't deleted: it is pinned")
    expect(Appwork::Gtd::Project.exists?(project.id)).to be(true)
  end

  it "flashes a refused action delete (a host foreign key) too" do
    action = create(:appwork_gtd_action, owner: ada, title: "File it")
    allow_any_instance_of(Appwork::Gtd::Action).to receive(:destroy).and_raise(ActiveRecord::InvalidForeignKey)

    delete "/gtd/actions/#{action.id}"

    expect(response).to redirect_to("/gtd/actions/#{action.id}")
    expect(flash[:alert]).to eq("“File it” wasn't deleted: other records still refer to it")
  end

  it "deletes an unpinned project" do
    project = create(:appwork_gtd_project, owner: ada, name: "Garden")

    delete "/gtd/projects/#{project.id}"

    expect(response).to redirect_to("/gtd/projects")
    expect(Appwork::Gtd::Project.exists?(project.id)).to be(false)
  end
end
