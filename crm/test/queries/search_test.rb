require "test_helper"

class Appwork::Crm::SearchTest < ActiveSupport::TestCase
  test "groups the matches by kind, every status and stage, with the total beyond the limit" do
    create(:appwork_crm_lead, first_name: "Ann", status: :disqualified)
    create(:appwork_crm_contact, first_name: "Annette")
    create(:appwork_crm_contact, first_name: "Annabel")
    create(:appwork_crm_company, name: "Annex Ltd")
    create(:appwork_crm_deal, name: "Annual plan", stage: stage(:won))
    create(:appwork_crm_contact, first_name: "Zed")

    groups = Appwork::Crm::Search.new(" ann ", limit: 1).groups

    assert_equal %i[leads contacts companies deals], groups.map(&:key)
    assert_equal [ 1, 2, 1, 1 ], groups.map(&:total)
    assert_equal [ "Annabel" ], groups.find { |g| g.key == :contacts }.records.map(&:first_name) # by name (both Smith)
  end

  test "has no companies in individual mode, and nothing for a blank term" do
    with_mode("individual") { assert_equal %i[leads contacts deals], Appwork::Crm::Search.new("x").groups.map(&:key) }
    assert_equal [], Appwork::Crm::Search.new(" ").groups
  end
end
