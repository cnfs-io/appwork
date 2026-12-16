require "test_helper"

# Every list's filters, sort and page (partitia-ui's list base, on RubyUI's DataTable) in the
# query string, and the search box across leads, contacts, companies and deals
class Appwork::Crm::ListsTest < ActionDispatch::IntegrationTest
  setup do
    @yann = create(:person, name: "Yann")
    @zaki = create(:person, name: "Zaki")
    sign_in @yann
  end

  def names(table) = page.css("##{table} tbody tr td:first-child a").map(&:text)

  def leads
    create(:appwork_crm_lead, first_name: "Priya", last_name: "Nair", company_name: "Meridian", source: "referral", owner: @yann, created_at: Time.zone.local(2026, 11, 2))
    create(:appwork_crm_lead, first_name: "Sofia", last_name: "Lund", source: "event", owner: @zaki, created_at: Time.zone.local(2026, 12, 1))
    create(:appwork_crm_lead, first_name: "Gone", last_name: "Away", status: :disqualified, owner: @yann)
  end

  def contacts
    @acme = create(:appwork_crm_company, name: "Acme")
    @globex = create(:appwork_crm_company, name: "Globex")
    create(:appwork_crm_contact, first_name: "Alice", last_name: "Moreau", company: @globex, owner: @yann)
    create(:appwork_crm_contact, first_name: "Bruno", last_name: "Costa", company: @acme, owner: @zaki, email: "bruno@acme.test")
  end

  def deals
    create(:appwork_crm_deal, name: "Small", amount: 100, stage: stage(:qualification), owner: @yann, expected_close_on: Date.new(2027, 1, 10))
    create(:appwork_crm_deal, name: "Big", amount: 5000, stage: stage(:negotiation), owner: @zaki, contact: create(:appwork_crm_contact, first_name: "Alice"))
    create(:appwork_crm_deal, name: "Closed", amount: 900, stage: stage(:won))
  end

  test "leads filter by text, status, source, owner and created day, in the URL" do
    leads

    get "/crm/leads", params: { q: "meridian" }

    assert_equal [ "Priya Nair" ], names(:leads)

    get "/crm/leads", params: { status: "all" }

    assert_includes names(:leads), "Gone Away"

    get "/crm/leads", params: { source: "event" }

    assert_equal [ "Sofia Lund" ], names(:leads)

    get "/crm/leads", params: { owner: "mine" }

    assert_equal [ "Priya Nair" ], names(:leads)

    get "/crm/leads", params: { owner: @zaki.to_gid.to_s }

    assert_equal [ "Sofia Lund" ], names(:leads)

    get "/crm/leads", params: { created_from: "2026-11-01", created_to: "2026-11-30" }

    assert_equal [ "Priya Nair" ], names(:leads)
    assert_equal "2026-11-01", page.at("input[name=created_from]")["value"]
  end

  test "leads sort by a column header (ascending, descending, then the default), newest first by default" do
    leads

    get "/crm/leads"

    assert_equal [ "Sofia Lund", "Priya Nair" ], names(:leads)
    assert_equal "descending", page.at("#leads th[data-sort=created]")["aria-sort"]

    get page.at("#leads th[data-sort=name] a")["href"]

    assert_equal "/crm/leads?sort=name&direction=asc", request.fullpath
    assert_equal [ "Sofia Lund", "Priya Nair" ], names(:leads) # Lund, Nair
    assert_equal "ascending", page.at("#leads th[data-sort=name]")["aria-sort"]

    get page.at("#leads th[data-sort=name] a")["href"]

    assert_equal [ "Priya Nair", "Sofia Lund" ], names(:leads)
    assert_equal "/crm/leads", page.at("#leads th[data-sort=name] a")["href"]
  end

  test "leads are RubyUI's DataTable: a frame, the debounced search, filters applied on change" do
    leads

    get "/crm/leads", params: { q: "nair", source: "referral" }

    frame = page.at("turbo-frame#leads_list")

    assert_equal "advance", frame["data-turbo-action"]
    search = frame.at("form[data-controller='ruby-ui--data-table-search']")

    assert_equal({ "action" => "/crm/leads", "data-turbo-frame" => "leads_list" }, search.to_h.slice("action", "data-turbo-frame"))
    assert_equal "nair", search.at("input[name=q]")["value"]
    filters = frame.at("form[data-list=filters]")

    assert_equal({ "data-controller" => "partitia-ui--list-filters", "data-turbo-frame" => "leads_list" }, filters.to_h.slice("data-controller", "data-turbo-frame"))
    assert_equal "referral", filters.at("select[name=source] option[selected]")["value"]
    assert_equal "nair", filters.at("input[type=hidden][name=q]")["value"]
  end

  test "leads page 25 at a time, keeping the filters and sort in the page links" do
    leads
    create_list(:appwork_crm_lead, 26, last_name: "Paged", owner: @yann)

    get "/crm/leads", params: { q: "paged", sort: "name" }

    assert_equal 25, names(:leads).size
    assert_equal "1–25 of 26", page.at("[data-list=count]").text
    assert_equal "1", page.at("nav[role=navigation] a[aria-current=page]").text

    get page.css("nav[role=navigation] a").find { it.text == "2" }["href"]

    assert_equal "/crm/leads?q=paged&sort=name&direction=asc&page=2", request.fullpath
    assert_equal 1, names(:leads).size

    get "/crm/leads", params: { q: "paged", page: "99" }

    assert_equal 1, names(:leads).size # the last page
  end

  test "leads say nothing matches when filtered to nothing, and ignore what they do not know" do
    leads

    get "/crm/leads", params: { q: "zzz" }

    assert_includes page.at("#leads tbody").text, "Nothing matches these filters."
    assert_equal "/crm/leads", page.at("a[data-list=clear]")["href"]

    get "/crm/leads", params: { status: "1); DROP TABLE x", sort: "owner_id", owner: "Person/1" }

    assert_response :ok
    assert_equal [ "Sofia Lund", "Priya Nair" ], names(:leads)
  end

  test "contacts filter by text, company and owner; sort by name, company or email" do
    contacts

    get "/crm/contacts"

    assert_equal [ "Bruno Costa", "Alice Moreau" ], names(:contacts)

    get "/crm/contacts", params: { q: "acme.test" }

    assert_equal [ "Bruno Costa" ], names(:contacts)

    get "/crm/contacts", params: { company: @globex.id }

    assert_equal [ "Alice Moreau" ], names(:contacts)

    get "/crm/contacts", params: { owner: "mine" }

    assert_equal [ "Alice Moreau" ], names(:contacts)

    get "/crm/contacts", params: { sort: "company", direction: "desc" }

    assert_equal [ "Alice Moreau", "Bruno Costa" ], names(:contacts)
  end

  test "contacts have no company filter, column or sort in individual mode" do
    contacts

    with_mode("individual") do
      get "/crm/contacts", params: { company: @globex.id, sort: "company" }

      assert_nil page.at("select[name=company]")
      assert_nil page.at("#contacts th[data-sort=company]")
      refute_includes page.css("#contacts th").map(&:text), "Company"
      assert_equal [ "Bruno Costa", "Alice Moreau" ], names(:contacts)
    end
  end

  test "companies filter by text, industry and owner; sort by name or industry" do
    create(:appwork_crm_company, name: "Acme", industry: "Logistics", owner: @yann)
    create(:appwork_crm_company, name: "Globex", industry: "Health", owner: @zaki)

    get "/crm/companies", params: { industry: "Health" }

    assert_equal [ "Globex" ], names(:companies)
    assert_equal %w[Any Health Logistics], page.css("select[name=industry] option").map(&:text)

    get "/crm/companies", params: { owner: "mine" }

    assert_equal [ "Acme" ], names(:companies)

    get "/crm/companies", params: { sort: "name", direction: "desc" }

    assert_equal %w[Globex Acme], names(:companies)
  end

  test "deals filter by text, stage (an id, won, lost or all), owner and expected close" do
    deals

    get "/crm/deals"

    assert_same_elements %w[Small Big], names(:deals)

    get "/crm/deals", params: { q: "alice" }

    assert_equal [ "Big" ], names(:deals)

    get "/crm/deals", params: { stage: "won" }

    assert_equal [ "Closed" ], names(:deals)

    get "/crm/deals", params: { stage: "all" }

    assert_same_elements %w[Small Big Closed], names(:deals)

    get "/crm/deals", params: { owner: "mine" }

    assert_equal [ "Small" ], names(:deals)

    get "/crm/deals", params: { close_from: "2027-01-01", close_to: "2027-01-31" }

    assert_equal [ "Small" ], names(:deals)
    assert_includes page.at("main").text, "$100 in this list"
  end

  test "deals sort by amount, stage and name" do
    deals

    get "/crm/deals", params: { sort: "amount", direction: "desc" }

    assert_equal %w[Big Small], names(:deals)

    get "/crm/deals", params: { sort: "stage" }

    assert_equal %w[Small Big], names(:deals)
    assert_equal "/crm/deals?sort=stage&direction=desc", page.at("#deals th[data-sort=stage] a")["href"]

    get "/crm/deals", params: { sort: "stage", direction: "desc" }

    assert_equal %w[Big Small], names(:deals)
  end

  test "deals keep the sort in the filter form, and the filters in the header links" do
    deals

    get "/crm/deals", params: { q: "a", sort: "amount", page: "1" }

    assert_equal "amount", page.at("form[data-list=filters] input[name=sort]")["value"]
    assert_equal "asc", page.at("form[data-list=filters] input[name=direction]")["value"]
    assert_equal "amount", page.at("form[data-controller='ruby-ui--data-table-search'] input[name=sort]")["value"]
    assert_equal "/crm/deals?q=a&sort=name&direction=asc", page.at("#deals th[data-sort=name] a")["href"]
  end

  test "search has a box on every screen, and shows matches grouped by kind" do
    create(:appwork_crm_lead, first_name: "Moreau", last_name: "Lead")
    create(:appwork_crm_contact, first_name: "Alice", last_name: "Moreau")
    create(:appwork_crm_deal, name: "Moreau renewal", stage: stage(:lost))

    get "/crm"

    assert_equal "/crm/search", page.at("form[data-crm=search]")["action"]

    get "/crm/search", params: { q: "moreau" }

    assert_response :ok
    assert_equal "moreau", page.at("#crm_search")["value"]
    assert_includes page.at("#search_leads").text, "Moreau Lead"
    assert_includes page.at("#search_contacts").text, "Alice Moreau"
    [ "Moreau renewal", "Lost" ].each { assert_includes page.at("#search_deals").text, it }

    assert_nil page.at("#search_companies")
  end

  test "search links to the whole list, filtered the same way, past the first few" do
    11.times { |i| create(:appwork_crm_deal, name: "Plan #{i}", stage: stage(:won)) }

    get "/crm/search", params: { q: "plan" }

    link = page.at("#search_deals a[href*='/crm/deals?']")

    assert_equal "All 11", link.text
    get link["href"]

    assert_equal 11, names(:deals).size
  end

  test "search prompts with no term and says when nothing matches" do
    get "/crm/search"

    assert page.at("#search_prompt")

    get "/crm/search", params: { q: "zzz" }

    assert_includes page.at("#search_none").text, "zzz"
  end
end
