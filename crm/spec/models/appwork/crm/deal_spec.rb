require "rails_helper"

RSpec.describe Appwork::Crm::Deal do
  it "starts at the first open stage by position" do
    create(:appwork_crm_stage, name: "Discovery", position: 0)

    expect(create(:appwork_crm_deal).stage.name).to eq("Discovery")
  end

  it "stamps closed_at at a won or lost stage, and clears it when reopened" do
    deal = create(:appwork_crm_deal)
    expect(deal.closed_at).to be_nil

    deal.update!(stage: stage(:won))
    expect(deal.closed_at).to be_present
    expect(deal).to be_won

    deal.update!(stage: stage(:proposal))
    expect(deal.closed_at).to be_nil
    expect(deal).to be_open
  end

  it "closes by kind, whatever the stage is called" do
    churned = create(:appwork_crm_stage, name: "Churned", kind: :lost)
    deal = create(:appwork_crm_deal, stage: churned)

    expect(deal).to be_lost
    expect(deal.closed_at).to be_present
  end

  it "separates open deals from closed, won and lost ones" do
    open = create(:appwork_crm_deal, stage: stage(:negotiation))
    won = create(:appwork_crm_deal, stage: stage(:won))
    lost = create(:appwork_crm_deal, stage: stage(:lost))

    expect(described_class.open).to eq([ open ])
    expect(described_class.closed).to contain_exactly(won, lost)
    expect(described_class.won).to eq([ won ])
    expect(described_class.lost).to eq([ lost ])
  end

  it "rejects a negative amount, and needs a stage" do
    expect(build(:appwork_crm_deal, amount: -1)).not_to be_valid

    Appwork::Crm::Stage.delete_all
    expect(build(:appwork_crm_deal)).not_to be_valid
  end

  it "falls back to the contact's company for its account" do
    company = create(:appwork_crm_company)
    deal = create(:appwork_crm_deal, contact: create(:appwork_crm_contact, company: company))

    expect(deal.account).to eq(company)
  end
end
