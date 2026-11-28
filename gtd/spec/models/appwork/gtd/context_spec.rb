require "rails_helper"

RSpec.describe Appwork::Gtd::Context do
  it "is unique per owner, ignoring case; another owner may use the name" do
    ada = create(:person)
    create(:appwork_gtd_context, name: "@home", owner: ada)

    expect(build(:appwork_gtd_context, name: "@HOME", owner: ada)).not_to be_valid
    expect(build(:appwork_gtd_context, name: "@home")).to be_valid
  end
end
