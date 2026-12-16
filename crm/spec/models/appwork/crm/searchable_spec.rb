require "rails_helper"

# The search scope (Searchable): LIKE through Arel, so SQLite (our apps') or any database
RSpec.describe Appwork::Crm::Searchable do
  it "matches any searchable column, case-insensitively, with % and _ taken literally" do
    priya = create(:appwork_crm_lead, first_name: "Priya", company_name: "Meridian Health", phone: "+44 20 7946 0001")
    odd = create(:appwork_crm_lead, first_name: "Odd", email: "100%_sure@example.com")
    create(:appwork_crm_lead, first_name: "Sofia")

    expect(Appwork::Crm::Lead.search("meridian")).to eq([ priya ])
    expect(Appwork::Crm::Lead.search("7946")).to eq([ priya ])
    expect(Appwork::Crm::Lead.search("%_")).to eq([ odd ])
    expect(Appwork::Crm::Lead.search("  ").count).to eq(3)
  end

  it "finds companies by name, website or industry" do
    acme = create(:appwork_crm_company, name: "Acme", website: "acme.test", industry: "Logistics")
    create(:appwork_crm_company, name: "Globex")

    expect(Appwork::Crm::Company.search("LOGIST")).to eq([ acme ])
    expect(Appwork::Crm::Company.search("acme.t")).to eq([ acme ])
  end

  it "finds a deal by its name, its contact's, or in company mode its company's" do
    company = create(:appwork_crm_company, name: "Harbourview Logistics")
    contact = create(:appwork_crm_contact, first_name: "Alice", last_name: "Moreau")
    by_contact = create(:appwork_crm_deal, name: "Renewal", contact: contact)
    by_company = create(:appwork_crm_deal, name: "Expansion", company: company)
    create(:appwork_crm_deal, name: "Other")

    expect(Appwork::Crm::Deal.search("moreau")).to eq([ by_contact ])
    expect(Appwork::Crm::Deal.search("harbour")).to eq([ by_company ])
    expect(Appwork::Crm::Deal.search("expan")).to eq([ by_company ])
    with_mode("individual") { expect(Appwork::Crm::Deal.search("harbour")).to be_empty }
  end
end
