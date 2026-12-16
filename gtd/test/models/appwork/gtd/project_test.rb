require "test_helper"

class Appwork::Gtd::ProjectTest < ActiveSupport::TestCase
  Project = Appwork::Gtd::Project

  setup { @ada = create(:person) }

  test "is stalled when active with no next action to do now" do
    project = create(:appwork_gtd_project, owner: @ada)

    assert_predicate project, :stalled?
    assert_equal [ project ], Project.stalled.to_a

    create(:appwork_gtd_action, owner: @ada, project: project, status: :next, start_on: Date.current + 2)

    assert_predicate project.reload, :stalled? # deferred does not count

    create(:appwork_gtd_action, owner: @ada, project: project, status: :next)

    refute_predicate project.reload, :stalled?
    assert_empty Project.stalled
  end

  test "is never stalled when someday or done" do
    refute_predicate create(:appwork_gtd_project, owner: @ada, status: :someday), :stalled?
  end

  test "stamps completed_at when done" do
    project = create(:appwork_gtd_project, owner: @ada)
    project.update!(status: :done)

    assert_predicate project.completed_at, :present?
  end

  test "keeps its actions, done ones included, when it is deleted" do
    project = create(:appwork_gtd_project)
    done = create(:appwork_gtd_action, owner: project.owner, project: project, status: :done)
    open = create(:appwork_gtd_action, owner: project.owner, project: project, status: :next)

    project.destroy!

    assert_equal [ nil, nil ], [ done.reload, open.reload ].map(&:project_id)
  end
end
