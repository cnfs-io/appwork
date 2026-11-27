require "rails_helper"

# Every screen renders in the host's shell, with crm's section tabs
RSpec.describe "Appwork::Crm screens", type: :request do
  let(:ada) { create(:person, name: "Ada") }
  let(:company) { create(:appwork_crm_company, name: "Acme", owner: ada) }
  let(:contact) { create(:appwork_crm_contact, first_name: "Wile", last_name: "Coyote", company: company, owner: ada) }
  let(:deal) { create(:appwork_crm_deal, name: "Rocket skates", contact: contact, company: company, stage: :proposal, amount: 1200) }
  let(:lead) { create(:appwork_crm_lead, first_name: "Marge", company_name: "Brainerd PD", owner: ada) }

  def page = Nokogiri::HTML(response.body)

  it "asks a signed-out visitor to sign in (401), with no CRM menu item" do
    get "/crm"

    expect(response).to have_http_status(:unauthorized)
    expect(page.at("[data-shell=brand]")).to be_present
    expect(page.text).to include("Sign in to use the CRM")
    expect(page.at("a[data-shell-nav=crm]")).to be_nil
  end

  context "signed in" do
    before { sign_in ada }

    it "shows the dashboard: figures, pipeline by stage, recent activity" do
      deal
      create(:appwork_crm_activity, subject: deal, body: "Pitched it", author: ada)

      get "/crm"

      expect(response).to have_http_status(:ok)
      expect(page.at("a[data-shell-nav=crm]")["aria-current"]).to eq("page")
      expect(page.at("[data-crm-stat=open_deals]").text).to include("1")
      expect(page.at("[data-crm-stage=proposal]").text).to include("1 deal", "$1,200")
      expect(page.text).to include("Rocket skates", "Pitched it")
    end

    it "renders every index, show, new and edit screen" do
      [ "/crm/leads", "/crm/leads/#{lead.id}", "/crm/leads/new", "/crm/leads/#{lead.id}/edit",
        "/crm/contacts", "/crm/contacts/#{contact.id}", "/crm/contacts/new", "/crm/contacts/#{contact.id}/edit",
        "/crm/companies", "/crm/companies/#{company.id}", "/crm/companies/new", "/crm/companies/#{company.id}/edit",
        "/crm/deals", "/crm/deals/#{deal.id}", "/crm/deals/new", "/crm/deals/#{deal.id}/edit" ].each do |path|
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
      expect(rows).to include("Marge")
      expect(rows).not_to include("Gone")

      get "/crm/leads", params: { status: "disqualified" }
      rows = page.css("#leads tbody tr").map(&:text).join
      expect(rows).to include("Gone")
      expect(rows).not_to include("Marge")
    end

    describe "individual mode" do
      it "has no Companies tab or screens, and no company columns" do
        with_mode("individual") do
          contact

          get "/crm/contacts"
          expect(page.at("[data-crm-section=companies]")).to be_nil
          expect(page.css("#contacts th").map(&:text)).not_to include("Company")

          get "/crm/companies"
          expect(response).to have_http_status(:not_found)
        end
      end
    end
  end
end
