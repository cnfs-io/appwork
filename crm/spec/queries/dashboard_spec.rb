require "rails_helper"

RSpec.describe Appwork::Crm::Dashboard do
  it "totals the open pipeline by stage, every open stage listed in position order" do
    create(:appwork_crm_deal, stage: stage(:proposal), amount: 100)
    create(:appwork_crm_deal, stage: stage(:proposal), amount: 50)
    create(:appwork_crm_deal, stage: stage(:lost), amount: 999)
    stage(:qualification).move!(:down)

    pipeline = described_class.new.pipeline

    expect(pipeline.map { |s| s.stage.name }).to eq(%w[Proposal Qualification Negotiation])
    expect(pipeline.find { |s| s.stage.name == "Proposal" }).to have_attributes(count: 2, amount: 150)
    expect(described_class.new.pipeline_amount).to eq(150)
  end

  it "counts what was won this month, at any won stage" do
    signed = create(:appwork_crm_stage, name: "Signed", kind: :won)
    create(:appwork_crm_deal, stage: stage(:won), amount: 300)
    create(:appwork_crm_deal, stage: signed, amount: 20)
    create(:appwork_crm_deal, stage: stage(:won), amount: 700, closed_at: 2.months.ago)

    expect(described_class.new.won_this_month).to eq(320)
  end
end
