require "test_helper"

class Appwork::Crm::DashboardTest < ActiveSupport::TestCase
  test "totals the open pipeline by stage, every open stage listed in position order" do
    create(:appwork_crm_deal, stage: stage(:proposal), amount: 100)
    create(:appwork_crm_deal, stage: stage(:proposal), amount: 50)
    create(:appwork_crm_deal, stage: stage(:lost), amount: 999)
    stage(:qualification).move!(:down)

    pipeline = Appwork::Crm::Dashboard.new.pipeline

    assert_equal %w[Proposal Qualification Negotiation], pipeline.map { |s| s.stage.name }
    assert_attributes pipeline.find { |s| s.stage.name == "Proposal" }, count: 2, amount: 150
    assert_equal 150, Appwork::Crm::Dashboard.new.pipeline_amount
  end

  test "counts what was won this month, at any won stage" do
    signed = create(:appwork_crm_stage, name: "Signed", kind: :won)
    create(:appwork_crm_deal, stage: stage(:won), amount: 300)
    create(:appwork_crm_deal, stage: signed, amount: 20)
    create(:appwork_crm_deal, stage: stage(:won), amount: 700, closed_at: 2.months.ago)

    assert_equal 320, Appwork::Crm::Dashboard.new.won_this_month
  end
end
