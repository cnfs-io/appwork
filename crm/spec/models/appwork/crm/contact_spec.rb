require "rails_helper"

RSpec.describe Appwork::Crm::Contact do
  it "keeps its email stripped and lowercased, blank as none" do
    expect(create(:appwork_crm_contact, email: "  Daniel@Harbourview.Example ").email).to eq("daniel@harbourview.example")
    expect(create(:appwork_crm_contact, email: " ").email).to be_nil
  end

  it "takes an email once, whatever its case, and the database holds it too" do
    create(:appwork_crm_contact, email: "daniel@harbourview.example")

    expect(build(:appwork_crm_contact, email: "DANIEL@harbourview.example")).not_to be_valid
    expect(build(:appwork_crm_contact, email: nil)).to be_valid
    expect { build(:appwork_crm_contact, email: "daniel@harbourview.example").save!(validate: false) }
      .to raise_error(ActiveRecord::RecordNotUnique)
  end
end
