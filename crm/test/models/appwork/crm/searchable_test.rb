require "test_helper"

# The search scope (Searchable): LIKE through Arel, so SQLite (our apps') or any database
class Appwork::Crm::SearchableTest < ActiveSupport::TestCase
  test "matches any searchable column, case-insensitively, with % and _ taken literally" do
    priya = create(:appwork_crm_lead, first_name: "Priya", company_name: "Meridian Health", phone: "+44 20 7946 0001")
    odd = create(:appwork_crm_lead, first_name: "Odd", email: "100%_sure@example.com")
    create(:appwork_crm_lead, first_name: "Sofia")

    assert_equal [ priya ], Appwork::Crm::Lead.search("meridian").to_a
    assert_equal [ priya ], Appwork::Crm::Lead.search("7946").to_a
    assert_equal [ odd ], Appwork::Crm::Lead.search("%_").to_a
    assert_equal 3, Appwork::Crm::Lead.search("  ").count
  end

  test "finds companies by name, website or industry" do
    acme = create(:appwork_crm_company, name: "Acme", website: "acme.test", industry: "Logistics")
    create(:appwork_crm_company, name: "Globex")

    assert_equal [ acme ], Appwork::Crm::Company.search("LOGIST").to_a
    assert_equal [ acme ], Appwork::Crm::Company.search("acme.t").to_a
  end

  test "finds a deal by its name, its contact's, or in company mode its company's" do
    company = create(:appwork_crm_company, name: "Harbourview Logistics")
    contact = create(:appwork_crm_contact, first_name: "Alice", last_name: "Moreau")
    by_contact = create(:appwork_crm_deal, name: "Renewal", contact: contact)
    by_company = create(:appwork_crm_deal, name: "Expansion", company: company)
    create(:appwork_crm_deal, name: "Other")

    assert_equal [ by_contact ], Appwork::Crm::Deal.search("moreau").to_a
    assert_equal [ by_company ], Appwork::Crm::Deal.search("harbour").to_a
    assert_equal [ by_company ], Appwork::Crm::Deal.search("expan").to_a
    with_mode("individual") { assert_empty Appwork::Crm::Deal.search("harbour") }
  end
end
