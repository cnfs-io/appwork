require "rails_helper"

RSpec.describe "Appwork::Gtd workflow", type: :request do
  let(:ada) { create(:person, name: "Ada") }

  def page = Nokogiri::HTML(response.body)

  before { sign_in ada }

  it "captures into the inbox, owned by the signed-in user" do
    post "/gtd/actions", params: { gtd_action: { title: "Buy milk" } }, headers: { "HTTP_REFERER" => "http://www.example.com/gtd/inbox" }

    expect(response).to redirect_to("/gtd/inbox")
    expect(Appwork::Gtd::Action.last).to have_attributes(title: "Buy milk", status: "inbox", owner: ada)
  end

  it "says why a blank capture failed" do
    post "/gtd/actions", params: { gtd_action: { title: "" } }

    follow_redirect!
    expect(page.at("#alert").text).to include("Title can't be blank")
  end

  it "clarifies an item into a next action, then moves on to the next inbox item" do
    first = create(:appwork_gtd_action, owner: ada, title: "First")
    second = create(:appwork_gtd_action, owner: ada, title: "Second")
    context = create(:appwork_gtd_context, owner: ada)

    post "/gtd/actions/#{second.id}/clarify", params: { as: "next", context_id: context.id }

    expect(second.reload).to have_attributes(status: "next", context: context)
    expect(response).to redirect_to("/gtd/actions/#{first.id}")
  end

  it "clarifies into a project, landing back on the empty inbox" do
    item = create(:appwork_gtd_action, owner: ada, title: "Move house")

    post "/gtd/actions/#{item.id}/clarify", params: { as: "project" }

    expect(Appwork::Gtd::Project.last.name).to eq("Move house")
    expect(response).to redirect_to("/gtd/inbox")
  end

  it "stays on the item with the reason when clarify fails" do
    item = create(:appwork_gtd_action, owner: ada)

    post "/gtd/actions/#{item.id}/clarify", params: { as: "waiting", waiting_for: "" }

    expect(response).to redirect_to("/gtd/actions/#{item.id}")
    follow_redirect!
    expect(page.at("#alert").text).to include("Say who you are waiting for")
  end

  it "completes and reopens an action" do
    action = create(:appwork_gtd_action, owner: ada, status: :next)

    patch "/gtd/actions/#{action.id}/complete"
    expect(action.reload).to be_done

    patch "/gtd/actions/#{action.id}/reopen"
    expect(action.reload).to be_next
  end

  it "edits an action, 422 with the errors when invalid" do
    action = create(:appwork_gtd_action, owner: ada, status: :next)

    patch "/gtd/actions/#{action.id}", params: { gtd_action: { title: "" } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(page.at("#form_errors").text).to include("Title can't be blank")

    patch "/gtd/actions/#{action.id}", params: { gtd_action: { title: "Renamed", due_on: "2030-05-01" } }
    expect(action.reload).to have_attributes(title: "Renamed", due_on: Date.new(2030, 5, 1))
  end

  it "adds a next action from a project's screen" do
    project = create(:appwork_gtd_project, owner: ada)

    post "/gtd/actions", params: { gtd_action: { title: "Draft copy", status: "next", project_id: project.id } },
                         headers: { "HTTP_REFERER" => "http://www.example.com/gtd/projects/#{project.id}" }

    expect(project.actions.last).to have_attributes(title: "Draft copy", status: "next")
    expect(response).to redirect_to("/gtd/projects/#{project.id}")
  end

  it "creates, renames, reorders and deletes contexts" do
    post "/gtd/contexts", params: { context: { name: "@home" } }
    post "/gtd/contexts", params: { context: { name: "@calls" } }
    home, calls = Appwork::Gtd::Context.order(:id).to_a
    expect([ home.position, calls.position ]).to eq([ 1, 2 ])

    patch "/gtd/contexts/#{calls.id}", params: { context: { name: "@phone", position: 0 } }
    expect(Appwork::Gtd::Context.owned_by(ada).ordered.map(&:name)).to eq(%w[@phone @home])

    post "/gtd/contexts", params: { context: { name: "@HOME" } }
    follow_redirect!
    expect(page.at("#alert").text).to include("Name has already been taken")

    delete "/gtd/contexts/#{home.id}"
    expect(Appwork::Gtd::Context.exists?(home.id)).to be(false)
  end

  it "marks the weekly review done" do
    post "/gtd/review", params: { review: { notes: "Good week" } }

    expect(Appwork::Gtd::Review.last).to have_attributes(notes: "Good week", owner: ada)
    follow_redirect!
    expect(page.at("#review_due")).to be_nil
  end
end
