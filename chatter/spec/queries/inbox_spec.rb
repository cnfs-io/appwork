require "rails_helper"

RSpec.describe Appwork::Chatter::Inbox do
  include ActiveSupport::Testing::TimeHelpers

  it "lists the participant's conversations, the most recently active first, with the last message" do
    alice, bob, carol = %w[Alice Bob Carol].map { |name| create(:person, name: name) }
    with_bob = Appwork::Chatter::Conversation.find_or_create_direct(alice, bob)
    with_carol = Appwork::Chatter::Conversation.find_or_create_direct(alice, carol)
    Appwork::Chatter::Conversation.find_or_create_direct(bob, carol) # not alice's
    travel_to(1.minute.from_now) { create(:appwork_chatter_message, conversation: with_bob, sender: bob, content: "first") }
    travel_to(2.minutes.from_now) { create(:appwork_chatter_message, conversation: with_bob, sender: alice, content: "latest") }

    entries = described_class.new(alice).entries

    expect(entries.map(&:conversation)).to eq([ with_bob, with_carol ])
    expect(entries.first).to have_attributes(title: "Bob", group: false, members: 2)
    expect(entries.first.last_message.content).to eq("latest")
    expect(entries.last.last_message).to be_nil
  end
end
