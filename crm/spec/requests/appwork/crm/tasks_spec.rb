require "rails_helper"

RSpec.describe "Appwork::Crm tasks", type: :request do
  let(:yann) { create(:person, name: "Yann") }
  let(:zaki) { create(:person, name: "Zaki") }
  let(:deal) { create(:appwork_crm_deal, name: "Basic Training — January") }

  def page = Nokogiri::HTML(response.body)

  def titles(css) = page.css("#{css} li[id^=task_] p.font-medium").map(&:text)

  before { sign_in yann }

  it "shows my open tasks grouped overdue, today, upcoming and no date, each linked to its record" do
    create(:appwork_crm_task, title: "Chase invoice", due_on: Date.current - 2, assignee: yann, subject: deal)
    create(:appwork_crm_task, title: "Call Alice", due_on: Date.current, assignee: yann)
    create(:appwork_crm_task, title: "Send deck", due_on: Date.current + 4, assignee: yann)
    create(:appwork_crm_task, title: "Tidy notes", assignee: yann)
    create(:appwork_crm_task, title: "Finished", assignee: yann, status: :done)
    create(:appwork_crm_task, title: "Zaki's", due_on: Date.current - 1, assignee: zaki)

    get "/crm/tasks"

    expect(response).to have_http_status(:ok)
    expect(page.at("[data-crm-section=tasks]")["aria-current"]).to eq("page")
    expect(page.css("[id^=tasks_]").map { |card| card["id"] }).to eq(%w[tasks_overdue tasks_today tasks_upcoming tasks_undated])
    expect(titles("#tasks_overdue")).to eq([ "Chase invoice" ])
    expect(titles("#tasks_today")).to eq([ "Call Alice" ])
    expect(titles("#tasks_upcoming")).to eq([ "Send deck" ])
    expect(titles("#tasks_undated")).to eq([ "Tidy notes" ])
    expect(page.at("#tasks_overdue a[href='/crm/deals/#{deal.id}']").text).to eq("Basic Training — January")
    expect(page.text).not_to include("Finished", "Zaki's")
  end

  it "shows the ones I finished under Done" do
    create(:appwork_crm_task, title: "Finished", assignee: yann, status: :done)
    create(:appwork_crm_task, title: "Still open", assignee: yann)

    get "/crm/tasks", params: { view: "done" }

    expect(titles("#tasks_done")).to eq([ "Finished" ])
    expect(page.at("#tasks_done [data-crm-task-toggle=todo]")).to be_present
  end

  it "says when there is nothing to do" do
    get "/crm/tasks"

    expect(page.at("#tasks_empty")).to be_present
  end

  it "quick-adds a task standing alone, for me, back to My tasks" do
    post "/crm/tasks", params: { task: { title: "Plan Q1", due_on: "2026-12-20" }, return_to: "/crm/tasks" }

    task = Appwork::Crm::Task.last
    expect(response).to redirect_to("/crm/tasks")
    expect(response).to have_http_status(:see_other)
    expect(task).to have_attributes(title: "Plan Q1", due_on: Date.new(2026, 12, 20), subject: nil, assignee: yann, creator: yann, status: "todo")
  end

  it "quick-adds a task about a record, for another candidate, back to the record" do
    post "/crm/tasks", params: { task: { title: "Send contract" }, subject_gid: deal.to_gid.to_s, assignee_gid: zaki.to_gid.to_s }

    expect(Appwork::Crm::Task.last).to have_attributes(subject: deal, assignee: zaki)
    expect(response).to redirect_to("/crm/deals/#{deal.id}")
  end

  it "keeps the task with me when the assignee is not a candidate" do
    stranger = create(:appwork_crm_company)

    post "/crm/tasks", params: { task: { title: "Sneaky" }, assignee_gid: stranger.to_gid.to_s }

    expect(Appwork::Crm::Task.last.assignee).to eq(yann)
  end

  it "refuses a subject that is not a crm record" do
    post "/crm/tasks", params: { task: { title: "Odd" }, subject_gid: zaki.to_gid.to_s }

    expect(response).to have_http_status(:not_found)
    expect(Appwork::Crm::Task.count).to eq(0)
  end

  it "says why a task without a title was not added" do
    post "/crm/tasks", params: { task: { title: "" }, return_to: "/crm/tasks" }

    follow_redirect!
    expect(page.at("#alert").text).to include("Title can't be blank")
  end

  it "never sends anyone off-site" do
    post "/crm/tasks", params: { task: { title: "Phish" }, return_to: "https://evil.example/" }

    expect(response).to redirect_to("/crm/tasks")
  end

  it "starts, marks done and reopens a task" do
    task = create(:appwork_crm_task, title: "Call", assignee: yann, subject: deal)

    patch "/crm/tasks/#{task.id}", params: { task: { status: "in_progress" }, return_to: "/crm/tasks" }
    expect(task.reload).to be_in_progress
    expect(response).to redirect_to("/crm/tasks")

    patch "/crm/tasks/#{task.id}", params: { task: { status: "done" } }
    expect(task.reload).to have_attributes(status: "done", completed_at: be_present, updater: yann)
    expect(response).to redirect_to("/crm/deals/#{deal.id}")
    follow_redirect!
    expect(page.text).to include("Done: Call.")

    patch "/crm/tasks/#{task.id}", params: { task: { status: "todo" } }
    expect(task.reload).to have_attributes(status: "todo", completed_at: nil)
  end

  it "reassigns a task only to a candidate" do
    task = create(:appwork_crm_task, assignee: yann)

    patch "/crm/tasks/#{task.id}", params: { assignee_gid: create(:appwork_crm_contact).to_gid.to_s }
    expect(task.reload.assignee).to eq(yann)

    patch "/crm/tasks/#{task.id}", params: { assignee_gid: zaki.to_gid.to_s }
    expect(task.reload.assignee).to eq(zaki)
  end

  it "deletes a task" do
    task = create(:appwork_crm_task, assignee: yann)

    delete "/crm/tasks/#{task.id}", params: { return_to: "/crm/tasks" }

    expect(response).to redirect_to("/crm/tasks")
    expect(Appwork::Crm::Task.exists?(task.id)).to be(false)
  end

  it "shows a record's open tasks on its page, with a quick add for it" do
    lead = create(:appwork_crm_lead, first_name: "Priya")
    create(:appwork_crm_task, title: "Call Priya", subject: lead, assignee: zaki, due_on: Date.current + 1)
    create(:appwork_crm_task, title: "Called", subject: lead, status: :done)
    create(:appwork_crm_task, title: "Elsewhere", assignee: yann)

    get "/crm/leads/#{lead.id}"

    expect(titles("#tasks")).to eq([ "Call Priya" ])
    expect(page.at("#tasks").text).to include("Zaki")
    expect(page.at("#new_task input[name=subject_gid]")["value"]).to eq(lead.to_gid.to_s)
    expect(page.at("#new_task input[name=return_to]")["value"]).to eq("/crm/leads/#{lead.id}")
    expect(page.at("#new_task select[name=assignee_gid] option")["value"]).to eq(yann.to_gid.to_s)
  end

  it "counts my overdue tasks on the dashboard" do
    create(:appwork_crm_task, due_on: Date.current - 1, assignee: yann)
    create(:appwork_crm_task, due_on: Date.current - 1, assignee: zaki)

    get "/crm"

    expect(page.at("[data-crm-stat=overdue_tasks]").text).to include("1")
  end
end
