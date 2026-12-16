require "test_helper"

class Appwork::Crm::MyTasksTest < ActiveSupport::TestCase
  test "groups one person's open tasks overdue, today, upcoming and no date, soonest first" do
    yann = create(:person, name: "Yann")
    today = Date.new(2026, 12, 15)
    older = create(:appwork_crm_task, title: "Older", due_on: today - 3, assignee: yann)
    late = create(:appwork_crm_task, title: "Late", due_on: today - 1, assignee: yann)
    now = create(:appwork_crm_task, title: "Now", due_on: today, assignee: yann)
    soon = create(:appwork_crm_task, title: "Soon", due_on: today + 2, assignee: yann)
    whenever = create(:appwork_crm_task, title: "Whenever", assignee: yann)
    create(:appwork_crm_task, title: "Done", due_on: today - 1, assignee: yann, status: :done)
    create(:appwork_crm_task, title: "Not mine", due_on: today - 1, assignee: create(:person))

    my_tasks = Appwork::Crm::MyTasks.new(assignee: yann, today: today)

    assert_equal({ overdue: [ older, late ], today: [ now ], upcoming: [ soon ], undated: [ whenever ] }, my_tasks.groups)
    assert_equal 2, my_tasks.overdue_count
    assert_equal [ "Done" ], my_tasks.done.map(&:title)
  end
end
