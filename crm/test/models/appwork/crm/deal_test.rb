require "test_helper"

class Appwork::Crm::DealTest < ActiveSupport::TestCase
  test "starts at the first open stage by position" do
    create(:appwork_crm_stage, name: "Discovery", position: 0)

    assert_equal "Discovery", create(:appwork_crm_deal).stage.name
  end

  test "stamps closed_at at a won or lost stage, and clears it when reopened" do
    deal = create(:appwork_crm_deal)

    assert_nil deal.closed_at

    deal.update!(stage: stage(:won))

    assert_predicate deal.closed_at, :present?
    assert_predicate deal, :won?

    deal.update!(stage: stage(:proposal))

    assert_nil deal.closed_at
    assert_predicate deal, :open?
  end

  test "closes by kind, whatever the stage is called" do
    churned = create(:appwork_crm_stage, name: "Churned", kind: :lost)
    deal = create(:appwork_crm_deal, stage: churned)

    assert_predicate deal, :lost?
    assert_predicate deal.closed_at, :present?
  end

  test "separates open deals from closed, won and lost ones" do
    open = create(:appwork_crm_deal, stage: stage(:negotiation))
    won = create(:appwork_crm_deal, stage: stage(:won))
    lost = create(:appwork_crm_deal, stage: stage(:lost))

    assert_equal [ open ], Appwork::Crm::Deal.open.to_a
    assert_same_elements [ won, lost ], Appwork::Crm::Deal.closed
    assert_equal [ won ], Appwork::Crm::Deal.won.to_a
    assert_equal [ lost ], Appwork::Crm::Deal.lost.to_a
  end

  test "rejects a negative amount, and needs a stage" do
    refute_predicate build(:appwork_crm_deal, amount: -1), :valid?

    Appwork::Crm::Stage.delete_all

    refute_predicate build(:appwork_crm_deal), :valid?
  end

  test "falls back to the contact's company for its account" do
    company = create(:appwork_crm_company)
    deal = create(:appwork_crm_deal, contact: create(:appwork_crm_contact, company: company))

    assert_equal company, deal.account
  end
end
