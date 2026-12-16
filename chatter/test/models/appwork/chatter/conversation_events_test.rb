require "test_helper"

class Appwork::Chatter::ConversationEventsTest < ActiveSupport::TestCase
  setup do
    @alice = create(:person, name: "Alice")
    @bob = create(:person, name: "Bob")
  end

  test "a direct conversation started: chatter.conversation.started, once" do
    conversation = nil
    event = assert_event_reported("chatter.conversation.started") do
      conversation = Appwork::Chatter::Conversation.find_or_create_direct(@alice, @bob)
    end

    assert_equal({ conversation_id: conversation.id, kind: "direct" }, event[:payload])
    assert_no_event_reported("chatter.conversation.started") { Appwork::Chatter::Conversation.find_or_create_direct(@bob, @alice) }
  end

  test "a group conversation started: its kind, never its name" do
    event = assert_event_reported("chatter.conversation.started", payload: { kind: "group" }) do
      Appwork::Chatter::Conversation.create!(kind: :group, name: "Launch")
    end

    refute_includes event[:payload].values, "Launch"
  end
end
