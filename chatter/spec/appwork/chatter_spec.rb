require "rails_helper"

RSpec.describe Appwork::Chatter do
  after { described_class.current_participant = nil }

  Controller = Struct.new(:current_user)
  View = Struct.new(:controller)

  it "takes the participant from the host controller's current_user by default" do
    expect(described_class.participant_for(Controller.new(:ada))).to eq(:ada)
    expect(described_class.participant_for(View.new(Controller.new(:ada)))).to eq(:ada) # a view: its controller
    expect(described_class.participant_for(Object.new)).to be_nil
  end

  it "takes the participant from the current_participant seam when set" do
    described_class.current_participant = ->(_controller) { :bob }

    expect(described_class.participant_for(Controller.new(:ada))).to eq(:bob)
  end

  it "offers no candidates until the host says whom" do
    expect(described_class.participant_candidates.call).to eq([])
  end

  it "registers Messages in the shell's main menu, for participants only" do
    item = Partitia::Support.navigation.items(:main, context: :default).find { |i| i.id == :messages }

    expect(item).to have_attributes(label: "appwork_chatter.navigation.messages", icon: "message")
    expect(item.contexts).to eq(%i[default tenant])
    expect(item.visible?(View.new(Controller.new(:ada)))).to be(true)
    expect(item.visible?(View.new(Controller.new(nil)))).to be(false)
  end
end
