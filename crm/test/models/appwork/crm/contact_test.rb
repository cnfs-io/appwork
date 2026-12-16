require "test_helper"

class Appwork::Crm::ContactTest < ActiveSupport::TestCase
  test "keeps its email stripped and lowercased, blank as none" do
    assert_equal "daniel@harbourview.example", create(:appwork_crm_contact, email: "  Daniel@Harbourview.Example ").email
    assert_nil create(:appwork_crm_contact, email: " ").email
  end

  test "takes an email once, whatever its case, and the database holds it too" do
    create(:appwork_crm_contact, email: "daniel@harbourview.example")

    refute_predicate build(:appwork_crm_contact, email: "DANIEL@harbourview.example"), :valid?
    assert_predicate build(:appwork_crm_contact, email: nil), :valid?
    assert_raises(ActiveRecord::RecordNotUnique) do
      build(:appwork_crm_contact, email: "daniel@harbourview.example").save!(validate: false)
    end
  end
end
