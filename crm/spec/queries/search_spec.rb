require "rails_helper"

RSpec.describe Appwork::Crm::Search do
  it "groups the matches by kind, every status and stage, with the total beyond the limit" do
    create(:appwork_crm_lead, first_name: "Ann", status: :disqualified)
    create(:appwork_crm_contact, first_name: "Annette")
    create(:appwork_crm_contact, first_name: "Annabel")
    create(:appwork_crm_company, name: "Annex Ltd")
    create(:appwork_crm_deal, name: "Annual plan", stage: stage(:won))
    create(:appwork_crm_contact, first_name: "Zed")

    groups = described_class.new(" ann ", limit: 1).groups

    expect(groups.map(&:key)).to eq(%i[leads contacts companies deals])
    expect(groups.map(&:total)).to eq([ 1, 2, 1, 1 ])
    expect(groups.find { |g| g.key == :contacts }.records.map(&:first_name)).to eq([ "Annabel" ]) # by name (both Smith)
  end

  it "has no companies in individual mode, and nothing for a blank term" do
    with_mode("individual") { expect(described_class.new("x").groups.map(&:key)).to eq(%i[leads contacts deals]) }
    expect(described_class.new(" ").groups).to eq([])
  end
end
