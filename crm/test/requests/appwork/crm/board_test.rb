require "test_helper"

class Appwork::Crm::BoardTest < ActionDispatch::IntegrationTest
  setup do
    @yann = create(:person, name: "Yann")
    @zaki = create(:person, name: "Zaki")
    sign_in @yann
  end

  def alice
    @alice ||= create(:appwork_crm_contact, first_name: "Alice", last_name: "Moreau", company: create(:appwork_crm_company, name: "Northside Institute"))
  end

  def column(stage_name) = page.at("[data-board-column='#{stage(stage_name).id}']")

  def cards(stage_name) = column(stage_name).css("article[data-crm-deal] > div:first-child > a").map(&:text)

  test "shows a column per stage in pipeline order, each with its count and summed amount" do
    create(:appwork_crm_deal, name: "Basic — March", stage: stage(:qualification), amount: 600, owner: @yann)
    create(:appwork_crm_deal, name: "Basic — April", stage: stage(:qualification), amount: 650, owner: @zaki)
    create(:appwork_crm_deal, name: "Advanced Course", stage: stage(:negotiation), amount: 1800, owner: @yann)

    get "/crm/deals/board"

    assert_response :ok
    assert_equal "page", page.at("[data-crm-section=deals]")["aria-current"]
    assert_equal "page", page.at("[data-crm-view=board]")["aria-current"]
    assert_equal(Appwork::Crm::Stage.ordered.map { |s| s.id.to_s }, page.css("[data-board-column]").map { |c| c["data-board-column"] })
    assert_equal "2", column(:qualification).at("[data-board-count]").text
    assert_equal "$1,250", column(:qualification).at("[data-board-summary]").text
    assert_equal "0", column(:proposal).at("[data-board-count]").text
    assert_includes column(:proposal).text, "No deals"
    assert_equal "$1,800", column(:negotiation).at("[data-board-summary]").text
    assert_same_elements [ "Basic — March", "Basic — April" ], cards(:qualification)
  end

  test "puts the soonest expected close first and marks open deals past it, and deals with overdue tasks" do
    late = create(:appwork_crm_deal, name: "Leadership Program", stage: stage(:proposal), expected_close_on: Date.current - 3)
    create(:appwork_crm_deal, name: "Advanced Course", stage: stage(:proposal), expected_close_on: Date.current + 10)
    create(:appwork_crm_deal, name: "Basic — May", stage: stage(:proposal))
    create(:appwork_crm_task, title: "Call Alice about the LP intake", due_on: Date.current - 1, subject: late, assignee: @yann)

    get "/crm/deals/board"

    assert_equal [ "Leadership Program", "Advanced Course", "Basic — May" ], cards(:proposal)
    card = page.at("#deal_#{late.id}")

    assert card.at("[data-crm-past-due]")
    assert card.at("[data-crm-overdue-tasks]")
    assert_equal 2, page.css("[data-crm-past-due], [data-crm-overdue-tasks]").size
  end

  test "keeps won and lost columns to the last 30 days, says so, and links to the rest" do
    create(:appwork_crm_deal, name: "Basic — November", stage: stage(:won), amount: 600, closed_at: 3.days.ago)
    create(:appwork_crm_deal, name: "Basic — September", stage: stage(:won), amount: 600, closed_at: 60.days.ago)
    create(:appwork_crm_deal, name: "Basic — August", stage: stage(:won), amount: 600, closed_at: 90.days.ago)
    create(:appwork_crm_deal, name: "Advanced Course", stage: stage(:lost), amount: 1800, closed_at: 10.days.ago)

    get "/crm/deals/board"

    assert_equal [ "Basic — November" ], cards(:won)
    assert_equal "1", column(:won).at("[data-board-count]").text
    assert_equal "$600", column(:won).at("[data-board-summary]").text
    assert_equal "Last 30 days", column(:won).at("[data-board-note]").text
    assert_equal "2 more", column(:won).at("[data-board-more]").text
    assert_equal "/crm/deals?stage=#{stage(:won).id}", column(:won).at("[data-board-more]")["href"]
    assert_equal [ "Advanced Course" ], cards(:lost)
    assert_nil column(:lost).at("[data-board-more]")
    assert_nil column(:qualification).at("[data-board-note]")
  end

  test "shows everyone's deals by default, and only mine with Mine" do
    create(:appwork_crm_deal, name: "Basic — March", owner: @yann)
    create(:appwork_crm_deal, name: "Basic — April", owner: @zaki)

    get "/crm/deals/board"

    assert_same_elements [ "Basic — March", "Basic — April" ], cards(:qualification)
    assert_equal "Everyone", page.at("[data-crm=scopes] [aria-current=page]").text

    get "/crm/deals/board", params: { scope: "mine" }

    assert_equal [ "Basic — March" ], cards(:qualification)
    assert_equal "Mine", page.at("[data-crm=scopes] [aria-current=page]").text
    assert_equal "/crm/deals/board?scope=mine", page.at("input[name=return_to]")["value"]
  end

  test "shows the company and the contact on a card in company mode" do
    create(:appwork_crm_deal, name: "Leadership Program", contact: alice)

    get "/crm/deals/board"

    assert_equal "Northside Institute · Alice Moreau", page.at("[data-crm-parties]").text
  end

  test "shows only the contact on a card in individual mode" do
    create(:appwork_crm_deal, name: "Leadership Program", contact: alice, company: alice.company)

    with_mode("individual") do
      get "/crm/deals/board"
    end

    assert_equal "Alice Moreau", page.at("[data-crm-parties]").text
    refute_includes page.text, "Northside Institute"
  end

  test "switches between the list and the board, and the dashboard links its pipeline to the board" do
    get "/crm/deals"

    assert_equal "/crm/deals/board", page.at("[data-crm-view=board]")["href"]
    assert_equal "page", page.at("[data-crm-view=list]")["aria-current"]

    get "/crm"

    assert_equal "/crm/deals/board", page.at("[data-crm-stat=pipeline]")["href"]
    assert_equal "/crm/deals/board", page.at("[data-crm=board]")["href"]
  end

  test "turns off Turbo's hover prefetch on the dashboard's tiles and stages, and the board's links" do
    get "/crm"

    assert_not_empty page.at("[data-crm-stat=pipeline]").ancestors("[data-turbo-prefetch=false]")
    assert_not_empty page.at("[data-crm=board]").ancestors("[data-turbo-prefetch=false]")

    get "/crm/deals/board"

    assert_equal "false", page.at("#board")["data-turbo-prefetch"]
  end
end

# Moving a card on the board
class Appwork::Crm::BoardMoveTest < ActionDispatch::IntegrationTest
  setup do
    yann = create(:person, name: "Yann")
    sign_in yann
    @deal = create(:appwork_crm_deal, name: "Advanced Course", stage: stage(:proposal), owner: yann)
  end

  def column(stage_name) = page.at("[data-board-column='#{stage(stage_name).id}']")

  def cards(stage_name) = column(stage_name).css("article[data-crm-deal] > div:first-child > a").map(&:text)

  def form(direction) = page.at("#deal_#{@deal.id} button[data-crm-move=#{direction}]").ancestors("form").first

  def submit(form, **overrides)
    fields = form.css("input[type=hidden]").to_h { |input| [ input["name"], input["value"] ] }
    select = form.at("select")
    fields[select["name"]] = select.at("option[selected]")["value"] if select
    patch form["action"], params: fields.except("_method", "authenticity_token").merge(overrides)
  end

  test "moves it back and on with the arrows, landing on the board" do
    get "/crm/deals/board"
    submit(form("previous"))

    assert_response :see_other
    assert_redirected_to "/crm/deals/board"
    assert_equal stage(:qualification), @deal.reload.stage

    follow_redirect!

    assert_includes page.text, "Moved Advanced Course to Qualification."
    assert_equal [ "Advanced Course" ], cards(:qualification)
    assert_nil page.at("#deal_#{@deal.id} [data-crm-move=previous]") # the first stage

    submit(form("next"))

    assert_equal stage(:proposal), @deal.reload.stage
  end

  test "moves it to any stage with the select, closing it at a won one" do
    get "/crm/deals/board", params: { scope: "mine" }
    submit(form("select"), stage_id: stage(:won).id)

    assert_redirected_to "/crm/deals/board?scope=mine"
    assert_predicate @deal.reload, :won?
    assert_predicate @deal.closed_at, :present?
    follow_redirect!

    assert_equal [ "Advanced Course" ], cards(:won)
    assert page.at("#deal_#{@deal.id} [data-crm-move=next]") # Won → Lost
  end

  test "comes back to the board with the reason when the stage is not there" do
    patch "/crm/deals/#{@deal.id}/stage", params: { stage_id: 0, return_to: "/crm/deals/board" }

    assert_redirected_to "/crm/deals/board"
    assert_equal stage(:proposal), @deal.reload.stage
  end

  test "ignores a return_to outside the app" do
    patch "/crm/deals/#{@deal.id}/stage", params: { stage_id: stage(:negotiation).id, return_to: "https://example.com/" }

    assert_redirected_to "/crm/deals/#{@deal.id}"
  end
end
