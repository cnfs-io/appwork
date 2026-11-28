require "rails_helper"

# Every screen renders in the host's shell, with gtd's tabs, and shows only the owner's records
RSpec.describe "Appwork::Gtd screens", type: :request do
  let(:ada) { create(:person, name: "Ada") }
  let(:context) { create(:appwork_gtd_context, owner: ada, name: "@calls") }
  let(:project) { create(:appwork_gtd_project, owner: ada, name: "Website") }
  let!(:item) { create(:appwork_gtd_action, owner: ada, title: "Idea") }
  let!(:next_action) { create(:appwork_gtd_action, owner: ada, status: :next, title: "Call the bank", context: context, project: project) }

  def page = Nokogiri::HTML(response.body)

  it "asks a signed-out visitor to sign in (401), with no GTD menu item" do
    get "/gtd"

    expect(response).to have_http_status(:unauthorized)
    expect(page.at("[data-shell=brand]")).to be_present
    expect(page.at("a[data-shell-nav=gtd]")).to be_nil
  end

  context "signed in" do
    before { sign_in ada }

    it "renders every screen" do
      [ "/gtd", "/gtd/inbox", "/gtd/next", "/gtd/waiting", "/gtd/someday", "/gtd/done", "/gtd/projects",
        "/gtd/projects/#{project.id}", "/gtd/projects/new", "/gtd/projects/#{project.id}/edit", "/gtd/contexts",
        "/gtd/review", "/gtd/actions/#{item.id}", "/gtd/actions/#{next_action.id}", "/gtd/actions/#{next_action.id}/edit" ].each do |path|
        get path
        expect(response).to have_http_status(:ok), "#{path}: #{response.status}"
        expect(page.at("[data-gtd=sections]")).to be_present
      end
    end

    it "shows the inbox with its count on the tab and the capture box" do
      get "/gtd"

      expect(page.at("a[data-shell-nav=gtd]")["aria-current"]).to eq("page")
      expect(page.at("[data-gtd=inbox-count]").text).to eq("1")
      expect(page.at("form#capture")).to be_present
      expect(page.css("[data-gtd=actions] li").map(&:text).join).to include("Idea")
    end

    it "groups next actions by context" do
      get "/gtd/next"

      expect(page.at("[data-gtd-context='#{context.id}']").text).to include("@calls", "Call the bank", "Website")
    end

    it "offers the clarify outcomes on an inbox item" do
      get "/gtd/actions/#{item.id}"

      expect(page.css("[data-gtd-clarify]").map { |b| b["data-gtd-clarify"] }).to eq(%w[next waiting done project someday trash])
    end

    it "flags a stalled project" do
      stalled = create(:appwork_gtd_project, owner: ada, name: "Taxes")

      get "/gtd/projects"
      expect(page.at("#project_#{stalled.id} [data-gtd=stalled]")).to be_present
      expect(page.at("#project_#{project.id} [data-gtd=stalled]")).to be_nil
    end

    it "never shows or finds another owner's records" do
      theirs = create(:appwork_gtd_action, title: "Grace's secret")

      get "/gtd"
      expect(page.text).not_to include("Grace's secret")

      get "/gtd/actions/#{theirs.id}"
      expect(response).to have_http_status(:not_found)
    end
  end
end
