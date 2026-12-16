require "test_helper"

class Appwork::Crm::TasksTest < ActionDispatch::IntegrationTest
  setup do
    @yann = create(:person, name: "Yann")
    @zaki = create(:person, name: "Zaki")
    @deal = create(:appwork_crm_deal, name: "Basic Training — January")
    sign_in @yann
  end

  def titles(css) = page.css("#{css} li[id^=task_] p.font-medium").map(&:text)

  test "shows my open tasks grouped overdue, today, upcoming and no date, each linked to its record" do
    create(:appwork_crm_task, title: "Chase invoice", due_on: Date.current - 2, assignee: @yann, subject: @deal)
    create(:appwork_crm_task, title: "Call Alice", due_on: Date.current, assignee: @yann)
    create(:appwork_crm_task, title: "Send deck", due_on: Date.current + 4, assignee: @yann)
    create(:appwork_crm_task, title: "Tidy notes", assignee: @yann)
    create(:appwork_crm_task, title: "Finished", assignee: @yann, status: :done)
    create(:appwork_crm_task, title: "Zaki's", due_on: Date.current - 1, assignee: @zaki)

    get "/crm/tasks"

    assert_response :ok
    assert_equal "page", page.at("[data-crm-section=tasks]")["aria-current"]
    assert_equal %w[tasks_overdue tasks_today tasks_upcoming tasks_undated], page.css("[id^=tasks_]").map { |card| card["id"] }
    assert_equal [ "Chase invoice" ], titles("#tasks_overdue")
    assert_equal [ "Call Alice" ], titles("#tasks_today")
    assert_equal [ "Send deck" ], titles("#tasks_upcoming")
    assert_equal [ "Tidy notes" ], titles("#tasks_undated")
    assert_equal "Basic Training — January", page.at("#tasks_overdue a[href='/crm/deals/#{@deal.id}']").text
    [ "Finished", "Zaki's" ].each { refute_includes page.text, it }
  end

  test "shows the ones I finished under Done" do
    create(:appwork_crm_task, title: "Finished", assignee: @yann, status: :done)
    create(:appwork_crm_task, title: "Still open", assignee: @yann)

    get "/crm/tasks", params: { view: "done" }

    assert_equal [ "Finished" ], titles("#tasks_done")
    assert page.at("#tasks_done [data-crm-task-toggle=todo]")
  end

  test "says when there is nothing to do" do
    get "/crm/tasks"

    assert page.at("#tasks_empty")
  end

  test "quick-adds a task standing alone, for me, back to My tasks" do
    post "/crm/tasks", params: { task: { title: "Plan Q1", due_on: "2026-12-20" }, return_to: "/crm/tasks" }

    task = Appwork::Crm::Task.last

    assert_redirected_to "/crm/tasks"
    assert_response :see_other
    assert_attributes task, title: "Plan Q1", due_on: Date.new(2026, 12, 20), subject: nil, assignee: @yann, creator: @yann, status: "todo"
  end

  test "quick-adds a task about a record, for another candidate, back to the record" do
    post "/crm/tasks", params: { task: { title: "Send contract" }, subject_gid: @deal.to_gid.to_s, assignee_gid: @zaki.to_gid.to_s }

    assert_attributes Appwork::Crm::Task.last, subject: @deal, assignee: @zaki
    assert_redirected_to "/crm/deals/#{@deal.id}"
  end

  test "keeps the task with me when the assignee is not a candidate" do
    stranger = create(:appwork_crm_company)

    post "/crm/tasks", params: { task: { title: "Sneaky" }, assignee_gid: stranger.to_gid.to_s }

    assert_equal @yann, Appwork::Crm::Task.last.assignee
  end

  test "refuses a subject that is not a crm record" do
    post "/crm/tasks", params: { task: { title: "Odd" }, subject_gid: @zaki.to_gid.to_s }

    assert_response :not_found
    assert_equal 0, Appwork::Crm::Task.count
  end

  test "says why a task without a title was not added" do
    post "/crm/tasks", params: { task: { title: "" }, return_to: "/crm/tasks" }

    follow_redirect!

    assert_includes page.at("#alert").text, "Title can't be blank"
  end

  test "never sends anyone off-site" do
    post "/crm/tasks", params: { task: { title: "Phish" }, return_to: "https://evil.example/" }

    assert_redirected_to "/crm/tasks"
  end

  test "starts, marks done and reopens a task" do
    task = create(:appwork_crm_task, title: "Call", assignee: @yann, subject: @deal)

    patch "/crm/tasks/#{task.id}", params: { task: { status: "in_progress" }, return_to: "/crm/tasks" }

    assert_predicate task.reload, :in_progress?
    assert_redirected_to "/crm/tasks"

    patch "/crm/tasks/#{task.id}", params: { task: { status: "done" } }

    assert_attributes task.reload, status: "done", updater: @yann
    assert_predicate task.completed_at, :present?
    assert_redirected_to "/crm/deals/#{@deal.id}"
    follow_redirect!

    assert_includes page.text, "Done: Call."

    patch "/crm/tasks/#{task.id}", params: { task: { status: "todo" } }

    assert_attributes task.reload, status: "todo", completed_at: nil
  end

  test "reassigns a task only to a candidate" do
    task = create(:appwork_crm_task, assignee: @yann)

    patch "/crm/tasks/#{task.id}", params: { assignee_gid: create(:appwork_crm_contact).to_gid.to_s }

    assert_equal @yann, task.reload.assignee

    patch "/crm/tasks/#{task.id}", params: { assignee_gid: @zaki.to_gid.to_s }

    assert_equal @zaki, task.reload.assignee
  end

  test "deletes a task" do
    task = create(:appwork_crm_task, assignee: @yann)

    delete "/crm/tasks/#{task.id}", params: { return_to: "/crm/tasks" }

    assert_redirected_to "/crm/tasks"
    assert_not Appwork::Crm::Task.exists?(task.id)
  end

  test "shows a record's open tasks on its page, with a quick add for it" do
    lead = create(:appwork_crm_lead, first_name: "Priya")
    create(:appwork_crm_task, title: "Call Priya", subject: lead, assignee: @zaki, due_on: Date.current + 1)
    create(:appwork_crm_task, title: "Called", subject: lead, status: :done)
    create(:appwork_crm_task, title: "Elsewhere", assignee: @yann)

    get "/crm/leads/#{lead.id}"

    assert_equal [ "Call Priya" ], titles("#tasks")
    assert_includes page.at("#tasks").text, "Zaki"
    assert_equal lead.to_gid.to_s, page.at("#new_task input[name=subject_gid]")["value"]
    assert_equal "/crm/leads/#{lead.id}", page.at("#new_task input[name=return_to]")["value"]
    assert_equal @yann.to_gid.to_s, page.at("#new_task select[name=assignee_gid] option")["value"]
  end

  test "counts my overdue tasks on the dashboard" do
    create(:appwork_crm_task, due_on: Date.current - 1, assignee: @yann)
    create(:appwork_crm_task, due_on: Date.current - 1, assignee: @zaki)

    get "/crm"

    assert_includes page.at("[data-crm-stat=overdue_tasks]").text, "1"
  end
end
