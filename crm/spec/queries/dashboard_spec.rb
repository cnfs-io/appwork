require "rails_helper"

RSpec.describe Appwork::Crm::Dashboard do
  it "totals the open pipeline by stage, every open stage listed" do
    create(:appwork_crm_deal, stage: :proposal, amount: 100)
    create(:appwork_crm_deal, stage: :proposal, amount: 50)
    create(:appwork_crm_deal, stage: :lost, amount: 999)

    pipeline = described_class.new.pipeline

    expect(pipeline.map(&:stage)).to eq(%w[qualification proposal negotiation])
    expect(pipeline.find { |s| s.stage == "proposal" }).to have_attributes(count: 2, amount: 150)
    expect(described_class.new.pipeline_amount).to eq(150)
  end

  it "counts what was won this month" do
    create(:appwork_crm_deal, stage: :won, amount: 300)
    create(:appwork_crm_deal, stage: :won, amount: 700, closed_at: 2.months.ago)

    expect(described_class.new.won_this_month).to eq(300)
  end
end
