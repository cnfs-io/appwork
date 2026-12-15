require "rails_helper"

# Every screen renders in the host's shell, with crm's section tabs
RSpec.describe "Appwork::Crm screens", type: :request do
  let(:yann) { create(:person, name: "Yann") }
  let(:company) { create(:appwork_crm_company, name: "Harbourview Logistics", owner: yann) }
  let(:contact) { create(:appwork_crm_contact, first_name: "Alice", last_name: "Moreau", company: company, owner: yann) }
  let(:deal) { create(:appwork_crm_deal, name: "Basic Training — January", contact: contact, company: company, stage: stage(:proposal), amount: 1200) }
  let(:lead) { create(:appwork_crm_lead, first_name: "Priya", company_name: "Meridian Health", owner: yann) }

  def page = Nokogiri::HTML(response.body)

  it "asks a signed-out visitor to sign in (401), with no CRM menu item" do
    get "/crm"

    expect(response).to have_http_status(:unauthorized)
    expect(page.at("[data-shell=brand]")).to be_present
    expect(page.text).to include("Sign in to use the CRM")
    expect(page.at("a[data-shell-nav=crm]")).to be_nil
  end

  context "signed in" do
    before { sign_in yann }

    it "shows the dashboard: figures, pipeline by stage, recent activity" do
      deal
      create(:appwork_crm_activity, subject: deal, body: "Pitched it", author: yann)

      get "/crm"

      expect(response).to have_http_status(:ok)
      expect(page.at("a[data-shell-nav=crm]")["aria-current"]).to eq("page")
      expect(page.at("[data-crm-stat=open_deals]").text).to include("1")
      expect(page.at("[data-crm-stage='#{stage(:proposal).id}']").text).to include("1 deal", "$1,200")
      expect(page.text).to include("Basic Training — January", "Pitched it")
    end

    it "renders every index, show, new and edit screen" do
      [ "/crm/leads", "/crm/leads/#{lead.id}", "/crm/leads/new", "/crm/leads/#{lead.id}/edit",
        "/crm/contacts", "/crm/contacts/#{contact.id}", "/crm/contacts/new", "/crm/contacts/#{contact.id}/edit",
        "/crm/companies", "/crm/companies/#{company.id}", "/crm/companies/new", "/crm/companies/#{company.id}/edit",
        "/crm/deals", "/crm/deals/#{deal.id}", "/crm/deals/new", "/crm/deals/#{deal.id}/edit", "/crm/pipeline" ].each do |path|
        get path
        expect(response).to have_http_status(:ok), "#{path}: #{response.status}"
        expect(page.at("[data-crm=sections]")).to be_present
      end
    end

    it "lists active leads by default, and one status when asked" do
      lead
      create(:appwork_crm_lead, first_name: "Gone", status: :disqualified)

      get "/crm/leads"
      rows = page.css("#leads tbody tr").map(&:text).join
      expect(rows).to include("Priya")
      expect(rows).not_to include("Gone")

      get "/crm/leads", params: { status: "disqualified" }
      rows = page.css("#leads tbody tr").map(&:text).join
      expect(rows).to include("Gone")
      expect(rows).not_to include("Priya")
    end

    it "shows a deal's details and activity on the left, its stages and parties on the right" do
      get "/crm/deals/#{deal.id}"

      left, right = page.css("main .lg\\:grid-cols-3 > div").to_a
      expect(left.at("#activity")).to be_present
      expect(left.text).to include("Expected close")
      expect(right.css("#stages button").map(&:text)).to eq(%w[Qualification Proposal Negotiation Won Lost])
      expect(right.at("#stages [aria-current=step]").text).to eq("Proposal")
      expect(right.at("#deal_contact a").text).to eq("Alice Moreau")
      expect(right.at("#deal_company a").text).to eq("Harbourview Logistics")
    end

    it "lists open deals by default, and one stage by its id" do
      deal
      create(:appwork_crm_deal, name: "Done", stage: stage(:won))

      get "/crm/deals"
      expect(page.css("#deals tbody").text).to include("Basic Training — January")
      expect(page.css("#deals tbody").text).not_to include("Done")

      get "/crm/deals", params: { stage: stage(:won).id }
      expect(page.css("#deals tbody").text).to include("Done")
      expect(page.css("#deals tbody").text).not_to include("Basic Training — January")
      expect(page.at("nav[aria-label=Filter] a[aria-current=page]").text).to eq("Won")
    end

    it "lists the pipeline's stages in order, with a Pipeline tab after Deals" do
      deal

      get "/crm/pipeline"

      expect(page.css("[data-crm=sections] a").map(&:text).last(2)).to eq(%w[Deals Pipeline])
      expect(page.at("[data-crm-section=stages]")["aria-current"]).to eq("page")
      expect(page.css("#stages input[name='stage[name]']").map { |i| i["value"] }).to eq(%w[Qualification Proposal Negotiation Won Lost])
      expect(page.at("#stage_#{stage(:proposal).id}").text).to include("1 deal")
      expect(page.at("#stages li:first-child [data-crm-move=up]")["disabled"]).to be_present
    end

    describe "individual mode" do
      it "has no Companies tab or screens, and no company columns" do
        with_mode("individual") do
          contact

          get "/crm/contacts"
          expect(page.at("[data-crm-section=companies]")).to be_nil
          expect(page.css("#contacts th").map(&:text)).not_to include("Company")

          get "/crm/deals/#{deal.id}"
          expect(page.at("#deal_contact")).to be_present
          expect(page.at("#deal_company")).to be_nil

          get "/crm/companies"
          expect(response).to have_http_status(:not_found)
        end
      end
    end
  end
end
