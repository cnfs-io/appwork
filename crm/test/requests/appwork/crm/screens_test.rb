require "test_helper"

# Every screen renders in the host's shell, with crm's section tabs
class Appwork::Crm::ScreensTest < ActionDispatch::IntegrationTest
  setup { @yann = create(:person, name: "Yann") }

  def company = @company ||= create(:appwork_crm_company, name: "Harbourview Logistics", owner: @yann)
  def contact = @contact ||= create(:appwork_crm_contact, first_name: "Alice", last_name: "Moreau", company: company, owner: @yann)
  def deal = @deal ||= create(:appwork_crm_deal, name: "Basic Training — January", contact: contact, company: company, stage: stage(:proposal), amount: 1200)
  def lead = @lead ||= create(:appwork_crm_lead, first_name: "Priya", company_name: "Meridian Health", owner: @yann)

  test "asks a signed-out visitor to sign in (401), with no CRM menu item" do
    get "/crm"

    assert_response :unauthorized
    assert page.at("[data-shell=brand]")
    assert page.at("[data-sign-in-required]") # partitia-ui's card, through partitia-support's require_principal
    assert_nil page.at("a[data-shell-nav=crm]")
  end

  test "shows the dashboard: figures, pipeline by stage, recent activity" do
    sign_in @yann
    deal
    create(:appwork_crm_activity, subject: deal, body: "Pitched it", author: @yann)

    get "/crm"

    assert_response :ok
    assert_equal "page", page.at("a[data-shell-nav=crm]")["aria-current"]
    assert_includes page.at("[data-crm-stat=open_deals]").text, "1"
    [ "1 deal", "$1,200" ].each { assert_includes page.at("[data-crm-stage='#{stage(:proposal).id}']").text, it }
    [ "Basic Training — January", "Pitched it" ].each { assert_includes page.text, it }
  end

  test "renders every index, show, new and edit screen" do
    sign_in @yann
    [ "/crm/leads", "/crm/leads/#{lead.id}", "/crm/leads/new", "/crm/leads/#{lead.id}/edit",
      "/crm/contacts", "/crm/contacts/#{contact.id}", "/crm/contacts/new", "/crm/contacts/#{contact.id}/edit",
      "/crm/companies", "/crm/companies/#{company.id}", "/crm/companies/new", "/crm/companies/#{company.id}/edit",
      "/crm/deals", "/crm/deals/#{deal.id}", "/crm/deals/new", "/crm/deals/#{deal.id}/edit", "/crm/pipeline" ].each do |path|
      get path

      assert_equal 200, response.status, "#{path}: #{response.status}"
      assert page.at("[data-crm=sections]"), path
    end
  end

  test "lists active leads by default, and one status when asked" do
    sign_in @yann
    lead
    create(:appwork_crm_lead, first_name: "Gone", status: :disqualified)

    get "/crm/leads"
    rows = page.css("#leads tbody tr").map(&:text).join

    assert_includes rows, "Priya"
    refute_includes rows, "Gone"

    get "/crm/leads", params: { status: "disqualified" }
    rows = page.css("#leads tbody tr").map(&:text).join

    assert_includes rows, "Gone"
    refute_includes rows, "Priya"
  end

  test "shows a deal's details and activity on the left, its stages and parties on the right" do
    sign_in @yann
    get "/crm/deals/#{deal.id}"

    left, right = page.css("main .lg\\:grid-cols-3 > div").to_a

    assert left.at("#activity")
    assert_includes left.text, "Expected close"
    assert_equal %w[Qualification Proposal Negotiation Won Lost], right.css("#stages button").map(&:text)
    assert_equal "Proposal", right.at("#stages [aria-current=step]").text
    assert_equal "Alice Moreau", right.at("#deal_contact a").text
    assert_equal "Harbourview Logistics", right.at("#deal_company a").text
  end

  test "lists open deals by default, and one stage by its id" do
    sign_in @yann
    deal
    create(:appwork_crm_deal, name: "Done", stage: stage(:won))

    get "/crm/deals"

    assert_includes page.css("#deals tbody").text, "Basic Training — January"
    refute_includes page.css("#deals tbody").text, "Done"

    get "/crm/deals", params: { stage: stage(:won).id }

    assert_includes page.css("#deals tbody").text, "Done"
    refute_includes page.css("#deals tbody").text, "Basic Training — January"
    assert_equal "Won", page.at("select[name=stage] option[selected]").text
  end

  test "lists the pipeline's stages in order, with a Pipeline tab after Deals" do
    sign_in @yann
    deal

    get "/crm/pipeline"

    assert_equal %w[Deals Pipeline], page.css("[data-crm=sections] a").map(&:text).last(2)
    assert_equal "page", page.at("[data-crm-section=stages]")["aria-current"]
    assert_equal %w[Qualification Proposal Negotiation Won Lost], page.css("#stages input[name='stage[name]']").map { |i| i["value"] }
    assert_includes page.at("#stage_#{stage(:proposal).id}").text, "1 deal"
    assert_predicate page.at("#stages li:first-child [data-crm-move=up]")["disabled"], :present?
  end

  test "has no Companies tab or screens, and no company columns, in individual mode" do
    sign_in @yann
    with_mode("individual") do
      contact

      get "/crm/contacts"

      assert_nil page.at("[data-crm-section=companies]")
      refute_includes page.css("#contacts th").map(&:text), "Company"

      get "/crm/deals/#{deal.id}"

      assert page.at("#deal_contact")
      assert_nil page.at("#deal_company")

      get "/crm/companies"

      assert_response :not_found
    end
  end
end
