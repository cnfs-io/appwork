require "rails_helper"

RSpec.describe Appwork::Crm::Lead do
  it "needs a first name and takes a valid email" do
    expect(build(:appwork_crm_lead, first_name: "")).not_to be_valid
    expect(build(:appwork_crm_lead, email: "nope")).not_to be_valid
    expect(build(:appwork_crm_lead, email: "a@b.co")).to be_valid
  end

  it "is active until disqualified or converted" do
    active = create(:appwork_crm_lead, status: :qualified)
    create(:appwork_crm_lead, status: :disqualified)

    expect(described_class.active).to eq([ active ])
  end

  it "searches name and email, case-insensitively" do
    priya = create(:appwork_crm_lead, first_name: "Priya", email: "pnair@example.com")
    create(:appwork_crm_lead, first_name: "Sofia")

    expect(described_class.search("PRIYA")).to eq([ priya ])
    expect(described_class.search("pnair")).to eq([ priya ])
  end

  it "takes its sources from the config, a host's own included" do
    expect(build(:appwork_crm_lead, source: "guest_event")).not_to be_valid

    ENV["APPWORK_CRM_SOURCES"] = "website,guest_event"
    Appwork::Crm::Config.reset_instance!

    expect(described_class.sources).to eq(%w[website guest_event])
    expect(build(:appwork_crm_lead, source: "guest_event")).to be_valid
    expect(build(:appwork_crm_lead, source: "referral")).not_to be_valid
    expect(described_class.source_options).to eq([ %w[website Website], [ "guest_event", "Guest event" ] ])
  ensure
    ENV.delete("APPWORK_CRM_SOURCES")
    Appwork::Crm::Config.reset_instance!
  end
end
