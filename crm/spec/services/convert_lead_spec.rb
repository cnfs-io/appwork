require "rails_helper"

RSpec.describe Appwork::Crm::ConvertLead do
  let(:owner) { create(:person) }
  let(:lead) { create(:appwork_crm_lead, first_name: "Daniel", last_name: "Okafor", email: "daniel@harbourview.example", company_name: "Harbourview Logistics", owner: owner) }

  it "makes a contact at the lead's company, a deal, and marks the lead converted" do
    result = described_class.call(lead: lead, deal: { name: "Basic Training — January", amount: "600" })

    expect(result).to be_success
    expect(result.contact).to have_attributes(name: "Daniel Okafor", email: "daniel@harbourview.example", owner: owner)
    expect(result.company.name).to eq("Harbourview Logistics")
    expect(result.contact.company).to eq(result.company)
    expect(result.deal).to have_attributes(name: "Basic Training — January", amount: 600, contact: result.contact, company: result.company)
    expect(result.deal.stage).to eq(stage(:qualification))
    expect(lead.reload).to have_attributes(status: "converted", contact: result.contact, deal: result.deal)
    expect(lead.converted_at).to be_present
  end

  it "joins an existing company by name, whatever its case" do
    harbourview = create(:appwork_crm_company, name: "Harbourview Logistics")
    lead.update!(company_name: "  harbourview logistics ")

    expect(described_class.call(lead: lead).contact.company).to eq(harbourview)
    expect(Appwork::Crm::Company.count).to eq(1)
  end

  it "opens no deal without a deal name" do
    result = described_class.call(lead: lead, deal: { name: "", amount: "10" })

    expect(result.deal).to be_nil
    expect(Appwork::Crm::Deal.count).to eq(0)
  end

  it "makes no company in individual mode" do
    with_mode("individual") do
      result = described_class.call(lead: lead)

      expect(result.contact.company).to be_nil
      expect(Appwork::Crm::Company.count).to eq(0)
    end
  end

  it "refuses a lead already converted or disqualified, changing nothing" do
    lead.update!(status: :disqualified)

    result = described_class.call(lead: lead)

    expect(result).not_to be_success
    expect(Appwork::Crm::Contact.count).to eq(0)
  end

  it "rolls everything back when the deal is invalid" do
    result = described_class.call(lead: lead, deal: { name: "Bad", amount: "-5" })

    expect(result.error).to match(/Amount/)
    expect(Appwork::Crm::Contact.count).to eq(0)
    expect(Appwork::Crm::Company.count).to eq(0)
    expect(lead.reload).to be_open
  end

  it "announces nothing when the conversion fails" do
    lead
    heard = events { described_class.call(lead: lead, deal: { name: "Bad", amount: "-5" }) }

    expect(heard).to be_empty
  end

  context "when the lead's email already belongs to a contact" do
    let(:harbourview) { create(:appwork_crm_company, name: "Harbourview Logistics") }
    let!(:daniel) { create(:appwork_crm_contact, first_name: "Dan", last_name: "Okafor", email: "Daniel@Harbourview.example", company: harbourview) }

    it "reuses that contact, and its company, for the deal and the lead" do
      result = described_class.call(lead: lead, deal: { name: "Advanced Course — March", amount: "900" })

      expect(result).to be_success
      expect(result).to be_contact_reused
      expect(result.contact).to eq(daniel)
      expect(result.company).to eq(harbourview)
      expect(result.deal).to have_attributes(contact: daniel, company: harbourview)
      expect(lead.reload).to have_attributes(status: "converted", contact: daniel, deal: result.deal)
      expect(Appwork::Crm::Contact.count).to eq(1)
      expect(Appwork::Crm::Company.count).to eq(1)
    end

    it "leaves the contact as it was" do
      expect { described_class.call(lead: lead) }.not_to(change { daniel.reload.attributes })
    end

    it "announces no crm.contact.created" do
      heard = events { described_class.call(lead: lead, deal: { name: "Advanced Course — March" }) }

      expect(heard.map(&:first)).to include("crm.deal.created", "crm.lead.converted")
      expect(heard.map(&:first)).not_to include("crm.contact.created")
    end

    it "finds or makes the lead's company when the contact has none" do
      daniel.update!(company: nil)

      result = described_class.call(lead: lead)

      expect(result.company).to eq(harbourview)
      expect(daniel.reload.company).to be_nil
    end
  end

  it "announces crm.contact.created when it makes the contact" do
    lead
    heard = events { described_class.call(lead: lead) }

    expect(heard.map(&:first)).to include("crm.contact.created", "crm.lead.converted")
  end

  it "joins an existing company by the lead's email domain when no name matches" do
    harbourview = create(:appwork_crm_company, name: "Harbourview Logistics Ltd", website: "https://www.Harbourview.example/about")
    create(:appwork_crm_company, name: "Not Harbourview", website: "https://harbourview.example.org")
    lead.update!(company_name: "Harbourview")

    expect(described_class.call(lead: lead).company).to eq(harbourview)
    expect(Appwork::Crm::Company.count).to eq(2)
  end

  it "joins a company by domain even when the lead names none" do
    harbourview = create(:appwork_crm_company, name: "Harbourview Logistics", website: "harbourview.example")
    lead.update!(company_name: nil)

    expect(described_class.call(lead: lead).company).to eq(harbourview)
  end
end
