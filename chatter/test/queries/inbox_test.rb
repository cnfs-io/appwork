require "test_helper"

class Appwork::Chatter::InboxTest < ActiveSupport::TestCase
  test "lists the participant's conversations, the most recently active first, with the last message" do
    alice, bob, carol = %w[Alice Bob Carol].map { |name| create(:person, name: name) }
    with_bob = Appwork::Chatter::Conversation.find_or_create_direct(alice, bob)
    with_carol = Appwork::Chatter::Conversation.find_or_create_direct(alice, carol)
    Appwork::Chatter::Conversation.find_or_create_direct(bob, carol) # not alice's
    travel_to(1.minute.from_now) { create(:appwork_chatter_message, conversation: with_bob, sender: bob, content: "first") }
    travel_to(2.minutes.from_now) { create(:appwork_chatter_message, conversation: with_bob, sender: alice, content: "latest") }

    entries = Appwork::Chatter::Inbox.new(alice).entries

    assert_equal [ with_bob, with_carol ], entries.map(&:conversation)
    assert_equal [ "Bob", false, 2 ], [ entries.first.title, entries.first.group, entries.first.members ]
    assert_equal "latest", entries.first.last_message.content
    assert_nil entries.last.last_message
  end
end
