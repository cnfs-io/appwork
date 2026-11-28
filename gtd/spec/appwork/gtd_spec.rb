require "rails_helper"

RSpec.describe Appwork::Gtd do
  after { described_class.reset! }

  Controller = Struct.new(:current_user)
  View = Struct.new(:controller)

  it "takes the owner from the host controller's current_user by default, or from the seam" do
    expect(described_class.owner_for(View.new(Controller.new(:ada)))).to eq(:ada)
    expect(described_class.owner_for(Object.new)).to be_nil

    described_class.current_owner = ->(_controller) { :bob }
    expect(described_class.owner_for(Controller.new(:ada))).to eq(:bob)
  end

  it "registers GTD in the shell's main menu, for signed-in users only" do
    item = Partitia::Support.navigation.items(:main, context: :default).find { |i| i.id == :gtd }

    expect(item).to have_attributes(label: "appwork_gtd.navigation.gtd", icon: "list")
    expect(item.visible?(View.new(Controller.new(:ada)))).to be(true)
    expect(item.visible?(View.new(Controller.new(nil)))).to be(false)
  end

  it "reads its settings from APPWORK_GTD_*" do
    ENV["APPWORK_GTD_REVIEW_INTERVAL_DAYS"] = "14"
    Appwork::Gtd::Config.reset_instance!

    expect(described_class.config.review_interval_days).to eq(14)
  ensure
    ENV.delete("APPWORK_GTD_REVIEW_INTERVAL_DAYS")
  end
end
