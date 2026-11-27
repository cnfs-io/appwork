require "rails_helper"

RSpec.describe Appwork::Crm::Deal do
  it "stamps closed_at when won or lost, and clears it when reopened" do
    deal = create(:appwork_crm_deal)
    expect(deal.closed_at).to be_nil

    deal.update!(stage: :won)
    expect(deal.closed_at).to be_present

    deal.update!(stage: :proposal)
    expect(deal.closed_at).to be_nil
  end

  it "separates open deals from closed ones" do
    open = create(:appwork_crm_deal, stage: :negotiation)
    create(:appwork_crm_deal, stage: :lost)

    expect(described_class.open).to eq([ open ])
  end

  it "rejects a negative amount and an unknown stage" do
    expect(build(:appwork_crm_deal, amount: -1)).not_to be_valid
    expect(build(:appwork_crm_deal, stage: "bogus")).not_to be_valid
  end

  it "falls back to the contact's company for its account" do
    company = create(:appwork_crm_company)
    deal = create(:appwork_crm_deal, contact: create(:appwork_crm_contact, company: company))

    expect(deal.account).to eq(company)
  end
end
