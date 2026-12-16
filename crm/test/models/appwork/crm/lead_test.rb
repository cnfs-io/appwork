require "test_helper"

class Appwork::Crm::LeadTest < ActiveSupport::TestCase
  teardown do
    ENV.delete("APPWORK_CRM_SOURCES")
    Appwork::Crm::Config.reset_instance!
  end

  test "needs a first name and takes a valid email" do
    refute_predicate build(:appwork_crm_lead, first_name: ""), :valid?
    refute_predicate build(:appwork_crm_lead, email: "nope"), :valid?
    assert_predicate build(:appwork_crm_lead, email: "a@b.co"), :valid?
  end

  test "is active until disqualified or converted" do
    active = create(:appwork_crm_lead, status: :qualified)
    create(:appwork_crm_lead, status: :disqualified)

    assert_equal [ active ], Appwork::Crm::Lead.active.to_a
  end

  test "searches name and email, case-insensitively" do
    priya = create(:appwork_crm_lead, first_name: "Priya", email: "pnair@example.com")
    create(:appwork_crm_lead, first_name: "Sofia")

    assert_equal [ priya ], Appwork::Crm::Lead.search("PRIYA").to_a
    assert_equal [ priya ], Appwork::Crm::Lead.search("pnair").to_a
  end

  test "takes its sources from the config, a host's own included" do
    refute_predicate build(:appwork_crm_lead, source: "guest_event"), :valid?

    ENV["APPWORK_CRM_SOURCES"] = "website,guest_event"
    Appwork::Crm::Config.reset_instance!

    assert_equal %w[website guest_event], Appwork::Crm::Lead.sources
    assert_predicate build(:appwork_crm_lead, source: "guest_event"), :valid?
    refute_predicate build(:appwork_crm_lead, source: "referral"), :valid?
    assert_equal [ %w[website Website], [ "guest_event", "Guest event" ] ], Appwork::Crm::Lead.source_options
  end
end
