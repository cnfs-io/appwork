require "test_helper"

class Appwork::Chatter::MessageTest < ActiveSupport::TestCase
  test "requires content" do
    refute_predicate build(:appwork_chatter_message, content: nil), :valid?
  end

  test "is listed oldest first by its conversation, with no default scope" do
    conversation = create(:appwork_chatter_conversation)
    newer = create(:appwork_chatter_message, conversation: conversation, created_at: 1.hour.ago)
    older = create(:appwork_chatter_message, conversation: conversation, created_at: 2.hours.ago)

    assert_equal [ older, newer ], conversation.messages.to_a
    refute_includes Appwork::Chatter::Message.all.to_sql, "ORDER BY"
  end

  test "needs a sender when sent, and outlives a deleted one" do
    refute_predicate build(:appwork_chatter_message, sender: nil), :valid?

    message = create(:appwork_chatter_message)
    message.sender.destroy
    message.reload

    assert_nil message.sender
    assert_predicate message.content, :present?
    assert_predicate message, :valid?
  end

  test "announces a created message (appwork_chatter.message.created), after its commit" do
    heard = []
    subscriber = ActiveSupport::Notifications.subscribe("appwork_chatter.message.created") { |event| heard << event.payload }

    message = create(:appwork_chatter_message)
    message.update!(content: "Edited")

    assert_equal [ { message_id: message.id, conversation_id: message.conversation_id, sender: message.sender.to_gid_param } ], heard
  ensure
    ActiveSupport::Notifications.unsubscribe(subscriber)
  end
end
