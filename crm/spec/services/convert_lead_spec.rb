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
end
