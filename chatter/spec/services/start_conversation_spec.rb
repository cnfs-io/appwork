require "rails_helper"

RSpec.describe Appwork::Chatter::StartConversation do
  let(:alice) { create(:person, name: "Alice") }
  let(:bob) { create(:person, name: "Bob") }

  it "finds the direct conversation again rather than starting a second" do
    first = described_class.call(starter: alice, kind: "direct", participant_gid: bob.to_gid.to_s)
    again = described_class.call(starter: bob, kind: "direct", participant_gid: alice.to_gid.to_s)

    expect(again).to eq(first)
  end

  it "accepts only participants, by GlobalID" do
    not_a_participant = Appwork::Chatter::Conversation.find_or_create_direct(alice, bob)

    conversation = described_class.call(starter: alice, kind: "direct", participant_gid: not_a_participant.to_gid.to_s)

    expect(conversation).not_to be_persisted
    expect(conversation.errors.full_messages).to eq([ "Choose someone to message." ])
  end

  it "refuses a group without a name" do
    conversation = described_class.call(starter: alice, kind: "group", member_gids: [ bob.to_gid.to_s ], name: " ")

    expect(conversation).not_to be_persisted
    expect(conversation.errors[:name]).to be_present
  end
end
