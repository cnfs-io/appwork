require "test_helper"

# gtd under a host that extends it (support D9): Action and Project are extension points; the
# dummy's ProjectExtension keeps a pinned project, and gtd says why instead of a 500
class Appwork::Gtd::HostExtensionTest < ActionDispatch::IntegrationTest
  setup do
    @ada = create(:person, name: "Ada")
    sign_in @ada
  end

  test "declares Action and Project as extension points, Project carrying the host's module" do
    assert_predicate Appwork::Gtd::Action, :extension_point?
    assert_predicate Appwork::Gtd::Project, :extension_point?
    assert_includes Appwork::Gtd::Project.ancestors, ProjectExtension
    assert Partitia::Support::Extensions.verify!
  end

  test "flashes a refused delete and keeps the project" do
    project = create(:appwork_gtd_project, owner: @ada, name: "Pinned: taxes")

    delete "/gtd/projects/#{project.id}"

    assert_redirected_to "/gtd/projects/#{project.id}"
    assert_equal "“Pinned: taxes” wasn't deleted: it is pinned", flash[:alert]
    assert Appwork::Gtd::Project.exists?(project.id)
  end

  test "flashes a refused action delete (a host foreign key) too" do
    action = create(:appwork_gtd_action, owner: @ada, title: "File it")

    stub_any_instance(Appwork::Gtd::Action, :destroy, -> { raise ActiveRecord::InvalidForeignKey }) do
      delete "/gtd/actions/#{action.id}"
    end

    assert_redirected_to "/gtd/actions/#{action.id}"
    assert_equal "“File it” wasn't deleted: other records still refer to it", flash[:alert]
  end

  test "deletes an unpinned project" do
    project = create(:appwork_gtd_project, owner: @ada, name: "Garden")

    delete "/gtd/projects/#{project.id}"

    assert_redirected_to "/gtd/projects"
    refute Appwork::Gtd::Project.exists?(project.id)
  end
end
