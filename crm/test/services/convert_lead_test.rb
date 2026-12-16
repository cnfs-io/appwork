require "test_helper"

class Appwork::Crm::ConvertLeadTest < ActiveSupport::TestCase
  setup do
    @owner = create(:person)
    @lead = create(:appwork_crm_lead, first_name: "Daniel", last_name: "Okafor", email: "daniel@harbourview.example", company_name: "Harbourview Logistics", owner: @owner)
  end

  def convert(**) = Appwork::Crm::ConvertLead.call(lead: @lead, **)

  test "makes a contact at the lead's company, a deal, and marks the lead converted" do
    result = convert(deal: { name: "Basic Training — January", amount: "600" })

    assert_predicate result, :success?
    assert_attributes result.contact, name: "Daniel Okafor", email: "daniel@harbourview.example", owner: @owner
    assert_equal "Harbourview Logistics", result.company.name
    assert_equal result.company, result.contact.company
    assert_attributes result.deal, name: "Basic Training — January", amount: 600, contact: result.contact, company: result.company
    assert_equal stage(:qualification), result.deal.stage
    assert_attributes @lead.reload, status: "converted", contact: result.contact, deal: result.deal
    assert_predicate @lead.converted_at, :present?
  end

  test "joins an existing company by name, whatever its case" do
    harbourview = create(:appwork_crm_company, name: "Harbourview Logistics")
    @lead.update!(company_name: "  harbourview logistics ")

    assert_equal harbourview, convert.contact.company
    assert_equal 1, Appwork::Crm::Company.count
  end

  test "opens no deal without a deal name" do
    result = convert(deal: { name: "", amount: "10" })

    assert_nil result.deal
    assert_equal 0, Appwork::Crm::Deal.count
  end

  test "makes no company in individual mode" do
    with_mode("individual") do
      result = convert

      assert_nil result.contact.company
      assert_equal 0, Appwork::Crm::Company.count
    end
  end

  test "refuses a lead already converted or disqualified, changing nothing" do
    @lead.update!(status: :disqualified)

    result = convert

    refute_predicate result, :success?
    assert_equal 0, Appwork::Crm::Contact.count
  end

  test "rolls everything back when the deal is invalid" do
    result = convert(deal: { name: "Bad", amount: "-5" })

    assert_match(/Amount/, result.error)
    assert_equal 0, Appwork::Crm::Contact.count
    assert_equal 0, Appwork::Crm::Company.count
    assert_predicate @lead.reload, :open?
  end

  test "announces nothing when the conversion fails" do
    assert_empty crm_events { convert(deal: { name: "Bad", amount: "-5" }) }
  end

  test "announces crm.contact.created when it makes the contact" do
    assert_events_reported([ { name: "crm.contact.created" }, { name: "crm.lead.converted" } ]) { convert }
  end

  test "joins an existing company by the lead's email domain when no name matches" do
    harbourview = create(:appwork_crm_company, name: "Harbourview Logistics Ltd", website: "https://www.Harbourview.example/about")
    create(:appwork_crm_company, name: "Not Harbourview", website: "https://harbourview.example.org")
    @lead.update!(company_name: "Harbourview")

    assert_equal harbourview, convert.company
    assert_equal 2, Appwork::Crm::Company.count
  end

  test "joins a company by domain even when the lead names none" do
    harbourview = create(:appwork_crm_company, name: "Harbourview Logistics", website: "harbourview.example")
    @lead.update!(company_name: nil)

    assert_equal harbourview, convert.company
  end
end

# When the lead's email already belongs to a contact
class Appwork::Crm::ConvertLeadToExistingContactTest < ActiveSupport::TestCase
  setup do
    @lead = create(:appwork_crm_lead, first_name: "Daniel", last_name: "Okafor", email: "daniel@harbourview.example", company_name: "Harbourview Logistics", owner: create(:person))
    @harbourview = create(:appwork_crm_company, name: "Harbourview Logistics")
    @daniel = create(:appwork_crm_contact, first_name: "Dan", last_name: "Okafor", email: "Daniel@Harbourview.example", company: @harbourview)
  end

  def convert(**) = Appwork::Crm::ConvertLead.call(lead: @lead, **)

  test "reuses that contact, and its company, for the deal and the lead" do
    result = convert(deal: { name: "Advanced Course — March", amount: "900" })

    assert_predicate result, :success?
    assert_predicate result, :contact_reused?
    assert_equal @daniel, result.contact
    assert_equal @harbourview, result.company
    assert_attributes result.deal, contact: @daniel, company: @harbourview
    assert_attributes @lead.reload, status: "converted", contact: @daniel, deal: result.deal
    assert_equal 1, Appwork::Crm::Contact.count
    assert_equal 1, Appwork::Crm::Company.count
  end

  test "leaves the contact as it was" do
    assert_no_changes -> { @daniel.reload.attributes } do
      convert
    end
  end

  test "announces no crm.contact.created" do
    assert_events_reported([ { name: "crm.deal.created" }, { name: "crm.lead.converted" } ]) do
      assert_no_event_reported("crm.contact.created") { convert(deal: { name: "Advanced Course — March" }) }
    end
  end

  test "finds or makes the lead's company when the contact has none" do
    @daniel.update!(company: nil)

    result = convert

    assert_equal @harbourview, result.company
    assert_nil @daniel.reload.company
  end
end
