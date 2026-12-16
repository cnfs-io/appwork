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
end
