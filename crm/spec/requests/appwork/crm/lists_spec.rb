require "rails_helper"

# Every list's filters, sort and page (partitia-ui's list base, on RubyUI's DataTable) in the
# query string, and the search box across leads, contacts, companies and deals
RSpec.describe "Appwork::Crm lists", type: :request do
  let(:yann) { create(:person, name: "Yann") }
  let(:zaki) { create(:person, name: "Zaki") }

  before { sign_in yann }

  def page = Nokogiri::HTML(response.body)

  def names(table) = page.css("##{table} tbody tr td:first-child a").map(&:text)

  describe "leads" do
    before do
      create(:appwork_crm_lead, first_name: "Priya", last_name: "Nair", company_name: "Meridian", source: "referral", owner: yann, created_at: Time.zone.local(2026, 11, 2))
      create(:appwork_crm_lead, first_name: "Sofia", last_name: "Lund", source: "event", owner: zaki, created_at: Time.zone.local(2026, 12, 1))
      create(:appwork_crm_lead, first_name: "Gone", last_name: "Away", status: :disqualified, owner: yann)
    end

    it "filters by text, status, source, owner and created day, in the URL" do
      get "/crm/leads", params: { q: "meridian" }
      expect(names(:leads)).to eq([ "Priya Nair" ])

      get "/crm/leads", params: { status: "all" }
      expect(names(:leads)).to include("Gone Away")

      get "/crm/leads", params: { source: "event" }
      expect(names(:leads)).to eq([ "Sofia Lund" ])

      get "/crm/leads", params: { owner: "mine" }
      expect(names(:leads)).to eq([ "Priya Nair" ])

      get "/crm/leads", params: { owner: zaki.to_gid.to_s }
      expect(names(:leads)).to eq([ "Sofia Lund" ])

      get "/crm/leads", params: { created_from: "2026-11-01", created_to: "2026-11-30" }
      expect(names(:leads)).to eq([ "Priya Nair" ])
      expect(page.at("input[name=created_from]")["value"]).to eq("2026-11-01")
    end

    it "sorts by a column header (ascending, descending, then the default), newest first by default" do
      get "/crm/leads"
      expect(names(:leads)).to eq([ "Sofia Lund", "Priya Nair" ])
      expect(page.at("#leads th[data-sort=created]")["aria-sort"]).to eq("descending")

      get page.at("#leads th[data-sort=name] a")["href"]
      expect(request.fullpath).to eq("/crm/leads?sort=name&direction=asc")
      expect(names(:leads)).to eq([ "Sofia Lund", "Priya Nair" ]) # Lund, Nair
      expect(page.at("#leads th[data-sort=name]")["aria-sort"]).to eq("ascending")

      get page.at("#leads th[data-sort=name] a")["href"]
      expect(names(:leads)).to eq([ "Priya Nair", "Sofia Lund" ])
      expect(page.at("#leads th[data-sort=name] a")["href"]).to eq("/crm/leads")
    end

    it "is RubyUI's DataTable: a frame, the debounced search, filters applied on change" do
      get "/crm/leads", params: { q: "nair", source: "referral" }

      frame = page.at("turbo-frame#leads_list")
      expect(frame["data-turbo-action"]).to eq("advance")
      search = frame.at("form[data-controller='ruby-ui--data-table-search']")
      expect(search.to_h).to include("action" => "/crm/leads", "data-turbo-frame" => "leads_list")
      expect(search.at("input[name=q]")["value"]).to eq("nair")
      filters = frame.at("form[data-list=filters]")
      expect(filters.to_h).to include("data-controller" => "partitia-ui--list-filters", "data-turbo-frame" => "leads_list")
      expect(filters.at("select[name=source] option[selected]")["value"]).to eq("referral")
      expect(filters.at("input[type=hidden][name=q]")["value"]).to eq("nair")
    end

    it "pages 25 at a time, keeping the filters and sort in the page links" do
      create_list(:appwork_crm_lead, 26, last_name: "Paged", owner: yann)

      get "/crm/leads", params: { q: "paged", sort: "name" }
      expect(names(:leads).size).to eq(25)
      expect(page.at("[data-list=count]").text).to eq("1–25 of 26")
      expect(page.at("nav[role=navigation] a[aria-current=page]").text).to eq("1")

      get page.css("nav[role=navigation] a").find { it.text == "2" }["href"]
      expect(request.fullpath).to eq("/crm/leads?q=paged&sort=name&direction=asc&page=2")
      expect(names(:leads).size).to eq(1)

      get "/crm/leads", params: { q: "paged", page: "99" }
      expect(names(:leads).size).to eq(1) # the last page
    end

    it "says nothing matches when filtered to nothing, and ignores what it does not know" do
      get "/crm/leads", params: { q: "zzz" }
      expect(page.at("#leads tbody").text).to include("Nothing matches these filters.")
      expect(page.at("a[data-list=clear]")["href"]).to eq("/crm/leads")

      get "/crm/leads", params: { status: "1); DROP TABLE x", sort: "owner_id", owner: "Person/1" }
      expect(response).to have_http_status(:ok)
      expect(names(:leads)).to eq([ "Sofia Lund", "Priya Nair" ])
    end
  end

  describe "contacts" do
    let(:acme) { create(:appwork_crm_company, name: "Acme") }
    let(:globex) { create(:appwork_crm_company, name: "Globex") }

    before do
      create(:appwork_crm_contact, first_name: "Alice", last_name: "Moreau", company: globex, owner: yann)
      create(:appwork_crm_contact, first_name: "Bruno", last_name: "Costa", company: acme, owner: zaki, email: "bruno@acme.test")
    end

    it "filters by text, company and owner; sorts by name, company or email" do
      get "/crm/contacts"
      expect(names(:contacts)).to eq([ "Bruno Costa", "Alice Moreau" ])

      get "/crm/contacts", params: { q: "acme.test" }
      expect(names(:contacts)).to eq([ "Bruno Costa" ])

      get "/crm/contacts", params: { company: globex.id }
      expect(names(:contacts)).to eq([ "Alice Moreau" ])

      get "/crm/contacts", params: { owner: "mine" }
      expect(names(:contacts)).to eq([ "Alice Moreau" ])

      get "/crm/contacts", params: { sort: "company", direction: "desc" }
      expect(names(:contacts)).to eq([ "Alice Moreau", "Bruno Costa" ])
    end

    it "has no company filter, column or sort in individual mode" do
      with_mode("individual") do
        get "/crm/contacts", params: { company: globex.id, sort: "company" }

        expect(page.at("select[name=company]")).to be_nil
        expect(page.at("#contacts th[data-sort=company]")).to be_nil
        expect(page.css("#contacts th").map(&:text)).not_to include("Company")
        expect(names(:contacts)).to eq([ "Bruno Costa", "Alice Moreau" ])
      end
    end
  end

  describe "companies" do
    it "filters by text, industry and owner; sorts by name or industry" do
      create(:appwork_crm_company, name: "Acme", industry: "Logistics", owner: yann)
      create(:appwork_crm_company, name: "Globex", industry: "Health", owner: zaki)

      get "/crm/companies", params: { industry: "Health" }
      expect(names(:companies)).to eq([ "Globex" ])
      expect(page.css("select[name=industry] option").map(&:text)).to eq(%w[Any Health Logistics])

      get "/crm/companies", params: { owner: "mine" }
      expect(names(:companies)).to eq([ "Acme" ])

      get "/crm/companies", params: { sort: "name", direction: "desc" }
      expect(names(:companies)).to eq(%w[Globex Acme])
    end
  end

  describe "deals" do
    before do
      create(:appwork_crm_deal, name: "Small", amount: 100, stage: stage(:qualification), owner: yann, expected_close_on: Date.new(2027, 1, 10))
      create(:appwork_crm_deal, name: "Big", amount: 5000, stage: stage(:negotiation), owner: zaki, contact: create(:appwork_crm_contact, first_name: "Alice"))
      create(:appwork_crm_deal, name: "Closed", amount: 900, stage: stage(:won))
    end

    it "filters by text, stage (an id, won, lost or all), owner and expected close" do
      get "/crm/deals"
      expect(names(:deals)).to contain_exactly("Small", "Big")

      get "/crm/deals", params: { q: "alice" }
      expect(names(:deals)).to eq([ "Big" ])

      get "/crm/deals", params: { stage: "won" }
      expect(names(:deals)).to eq([ "Closed" ])

      get "/crm/deals", params: { stage: "all" }
      expect(names(:deals)).to contain_exactly("Small", "Big", "Closed")

      get "/crm/deals", params: { owner: "mine" }
      expect(names(:deals)).to eq([ "Small" ])

      get "/crm/deals", params: { close_from: "2027-01-01", close_to: "2027-01-31" }
      expect(names(:deals)).to eq([ "Small" ])
      expect(page.at("main").text).to include("$100 in this list")
    end

    it "sorts by amount, stage and name" do
      get "/crm/deals", params: { sort: "amount", direction: "desc" }
      expect(names(:deals)).to eq(%w[Big Small])

      get "/crm/deals", params: { sort: "stage" }
      expect(names(:deals)).to eq(%w[Small Big])
      expect(page.at("#deals th[data-sort=stage] a")["href"]).to eq("/crm/deals?sort=stage&direction=desc")

      get "/crm/deals", params: { sort: "stage", direction: "desc" }
      expect(names(:deals)).to eq(%w[Big Small])
    end

    it "keeps the sort in the filter form, and the filters in the header links" do
      get "/crm/deals", params: { q: "a", sort: "amount", page: "1" }

      expect(page.at("form[data-list=filters] input[name=sort]")["value"]).to eq("amount")
      expect(page.at("form[data-list=filters] input[name=direction]")["value"]).to eq("asc")
      expect(page.at("form[data-controller='ruby-ui--data-table-search'] input[name=sort]")["value"]).to eq("amount")
      expect(page.at("#deals th[data-sort=name] a")["href"]).to eq("/crm/deals?q=a&sort=name&direction=asc")
    end
  end

  describe "search" do
    it "has a search box on every screen, and shows matches grouped by kind" do
      create(:appwork_crm_lead, first_name: "Moreau", last_name: "Lead")
      create(:appwork_crm_contact, first_name: "Alice", last_name: "Moreau")
      create(:appwork_crm_deal, name: "Moreau renewal", stage: stage(:lost))

      get "/crm"
      expect(page.at("form[data-crm=search]")["action"]).to eq("/crm/search")

      get "/crm/search", params: { q: "moreau" }
      expect(response).to have_http_status(:ok)
      expect(page.at("#crm_search")["value"]).to eq("moreau")
      expect(page.at("#search_leads").text).to include("Moreau Lead")
      expect(page.at("#search_contacts").text).to include("Alice Moreau")
      expect(page.at("#search_deals").text).to include("Moreau renewal", "Lost")
      expect(page.at("#search_companies")).to be_nil
    end

    it "links to the whole list, filtered the same way, past the first few" do
      11.times { |i| create(:appwork_crm_deal, name: "Plan #{i}", stage: stage(:won)) }

      get "/crm/search", params: { q: "plan" }

      link = page.at("#search_deals a[href*='/crm/deals?']")
      expect(link.text).to eq("All 11")
      get link["href"]
      expect(names(:deals).size).to eq(11)
    end

    it "prompts with no term and says when nothing matches" do
      get "/crm/search"
      expect(page.at("#search_prompt")).to be_present

      get "/crm/search", params: { q: "zzz" }
      expect(page.at("#search_none").text).to include("zzz")
    end
  end
end
