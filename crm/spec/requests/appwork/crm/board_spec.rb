require "rails_helper"

RSpec.describe "Appwork::Crm pipeline board", type: :request do
  let(:yann) { create(:person, name: "Yann") }
  let(:zaki) { create(:person, name: "Zaki") }
  let(:institute) { create(:appwork_crm_company, name: "Northside Institute") }
  let(:alice) { create(:appwork_crm_contact, first_name: "Alice", last_name: "Moreau", company: institute) }

  def page = Nokogiri::HTML(response.body)

  def column(stage_name) = page.at("[data-board-column='#{stage(stage_name).id}']")

  def cards(stage_name) = column(stage_name).css("article[data-crm-deal] > div:first-child > a").map(&:text)

  before { sign_in yann }

  it "shows a column per stage in pipeline order, each with its count and summed amount" do
    create(:appwork_crm_deal, name: "Basic — March", stage: stage(:qualification), amount: 600, owner: yann)
    create(:appwork_crm_deal, name: "Basic — April", stage: stage(:qualification), amount: 650, owner: zaki)
    create(:appwork_crm_deal, name: "Advanced Course", stage: stage(:negotiation), amount: 1800, owner: yann)

    get "/crm/deals/board"

    expect(response).to have_http_status(:ok)
    expect(page.at("[data-crm-section=deals]")["aria-current"]).to eq("page")
    expect(page.at("[data-crm-view=board]")["aria-current"]).to eq("page")
    expect(page.css("[data-board-column]").map { |c| c["data-board-column"] })
      .to eq(Appwork::Crm::Stage.ordered.map { |s| s.id.to_s })
    expect(column(:qualification).at("[data-board-count]").text).to eq("2")
    expect(column(:qualification).at("[data-board-summary]").text).to eq("$1,250")
    expect(column(:proposal).at("[data-board-count]").text).to eq("0")
    expect(column(:proposal).text).to include("No deals")
    expect(column(:negotiation).at("[data-board-summary]").text).to eq("$1,800")
    expect(cards(:qualification)).to contain_exactly("Basic — March", "Basic — April")
  end

  it "puts the soonest expected close first and marks open deals past it, and deals with overdue tasks" do
    late = create(:appwork_crm_deal, name: "Leadership Program", stage: stage(:proposal), expected_close_on: Date.current - 3)
    create(:appwork_crm_deal, name: "Advanced Course", stage: stage(:proposal), expected_close_on: Date.current + 10)
    create(:appwork_crm_deal, name: "Basic — May", stage: stage(:proposal))
    create(:appwork_crm_task, title: "Call Alice about the LP intake", due_on: Date.current - 1, subject: late, assignee: yann)

    get "/crm/deals/board"

    expect(cards(:proposal)).to eq([ "Leadership Program", "Advanced Course", "Basic — May" ])
    card = page.at("#deal_#{late.id}")
    expect(card.at("[data-crm-past-due]")).to be_present
    expect(card.at("[data-crm-overdue-tasks]")).to be_present
    expect(page.css("[data-crm-past-due], [data-crm-overdue-tasks]").size).to eq(2)
  end

  it "keeps won and lost columns to the last 30 days, says so, and links to the rest" do
    create(:appwork_crm_deal, name: "Basic — November", stage: stage(:won), amount: 600, closed_at: 3.days.ago)
    create(:appwork_crm_deal, name: "Basic — September", stage: stage(:won), amount: 600, closed_at: 60.days.ago)
    create(:appwork_crm_deal, name: "Basic — August", stage: stage(:won), amount: 600, closed_at: 90.days.ago)
    create(:appwork_crm_deal, name: "Advanced Course", stage: stage(:lost), amount: 1800, closed_at: 10.days.ago)

    get "/crm/deals/board"

    expect(cards(:won)).to eq([ "Basic — November" ])
    expect(column(:won).at("[data-board-count]").text).to eq("1")
    expect(column(:won).at("[data-board-summary]").text).to eq("$600")
    expect(column(:won).at("[data-board-note]").text).to eq("Last 30 days")
    expect(column(:won).at("[data-board-more]").text).to eq("2 more")
    expect(column(:won).at("[data-board-more]")["href"]).to eq("/crm/deals?stage=#{stage(:won).id}")
    expect(cards(:lost)).to eq([ "Advanced Course" ])
    expect(column(:lost).at("[data-board-more]")).to be_nil
    expect(column(:qualification).at("[data-board-note]")).to be_nil
  end

  it "shows everyone's deals by default, and only mine with Mine" do
    create(:appwork_crm_deal, name: "Basic — March", owner: yann)
    create(:appwork_crm_deal, name: "Basic — April", owner: zaki)

    get "/crm/deals/board"
    expect(cards(:qualification)).to contain_exactly("Basic — March", "Basic — April")
    expect(page.at("[data-crm=scopes] [aria-current=page]").text).to eq("Everyone")

    get "/crm/deals/board", params: { scope: "mine" }
    expect(cards(:qualification)).to eq([ "Basic — March" ])
    expect(page.at("[data-crm=scopes] [aria-current=page]").text).to eq("Mine")
    expect(page.at("input[name=return_to]")["value"]).to eq("/crm/deals/board?scope=mine")
  end

  describe "moving a card" do
    let!(:deal) { create(:appwork_crm_deal, name: "Advanced Course", stage: stage(:proposal), owner: yann) }

    def form(direction) = page.at("#deal_#{deal.id} button[data-crm-move=#{direction}]").ancestors("form").first

    def submit(form, **overrides)
      fields = form.css("input[type=hidden]").to_h { |input| [ input["name"], input["value"] ] }
      select = form.at("select")
      fields[select["name"]] = select.at("option[selected]")["value"] if select
      patch form["action"], params: fields.except("_method", "authenticity_token").merge(overrides)
    end

    it "moves it back and on with the arrows, landing on the board" do
      get "/crm/deals/board"
      submit(form("previous"))

      expect(response).to have_http_status(:see_other)
      expect(response).to redirect_to("/crm/deals/board")
      expect(deal.reload.stage).to eq(stage(:qualification))

      follow_redirect!
      expect(page.text).to include("Moved Advanced Course to Qualification.")
      expect(cards(:qualification)).to eq([ "Advanced Course" ])
      expect(page.at("#deal_#{deal.id} [data-crm-move=previous]")).to be_nil # the first stage

      submit(form("next"))
      expect(deal.reload.stage).to eq(stage(:proposal))
    end

    it "moves it to any stage with the select, closing it at a won one" do
      get "/crm/deals/board", params: { scope: "mine" }
      submit(form("select"), stage_id: stage(:won).id)

      expect(response).to redirect_to("/crm/deals/board?scope=mine")
      expect(deal.reload).to be_won
      expect(deal.closed_at).to be_present
      follow_redirect!
      expect(cards(:won)).to eq([ "Advanced Course" ])
      expect(page.at("#deal_#{deal.id} [data-crm-move=next]")).to be_present # Won → Lost
    end

    it "comes back to the board with the reason when the stage is not there" do
      patch "/crm/deals/#{deal.id}/stage", params: { stage_id: 0, return_to: "/crm/deals/board" }

      expect(response).to redirect_to("/crm/deals/board")
      expect(deal.reload.stage).to eq(stage(:proposal))
    end

    it "ignores a return_to outside the app" do
      patch "/crm/deals/#{deal.id}/stage", params: { stage_id: stage(:negotiation).id, return_to: "https://example.com/" }

      expect(response).to redirect_to("/crm/deals/#{deal.id}")
    end
  end

  it "shows the company and the contact on a card in company mode" do
    create(:appwork_crm_deal, name: "Leadership Program", contact: alice)

    get "/crm/deals/board"

    expect(page.at("[data-crm-parties]").text).to eq("Northside Institute · Alice Moreau")
  end

  it "shows only the contact on a card in individual mode" do
    create(:appwork_crm_deal, name: "Leadership Program", contact: alice, company: institute)

    with_mode("individual") do
      get "/crm/deals/board"
    end

    expect(page.at("[data-crm-parties]").text).to eq("Alice Moreau")
    expect(page.text).not_to include("Northside Institute")
  end

  it "switches between the list and the board, and the dashboard links its pipeline to the board" do
    get "/crm/deals"
    expect(page.at("[data-crm-view=board]")["href"]).to eq("/crm/deals/board")
    expect(page.at("[data-crm-view=list]")["aria-current"]).to eq("page")

    get "/crm"
    expect(page.at("[data-crm-stat=pipeline]")["href"]).to eq("/crm/deals/board")
    expect(page.at("[data-crm=board]")["href"]).to eq("/crm/deals/board")
  end

  it "turns off Turbo's hover prefetch on the dashboard's tiles and stages, and the board's links" do
    get "/crm"
    expect(page.at("[data-crm-stat=pipeline]").ancestors("[data-turbo-prefetch=false]")).not_to be_empty
    expect(page.at("[data-crm=board]").ancestors("[data-turbo-prefetch=false]")).not_to be_empty

    get "/crm/deals/board"
    expect(page.at("#board")["data-turbo-prefetch"]).to eq("false")
  end
end
