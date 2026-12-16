require "test_helper"

class Appwork::Chatter::DeliveryTest < ActiveSupport::TestCase
  include Turbo::Broadcastable::TestHelper

  test "appends a new message to its conversation's stream when it is created" do
    conversation = create(:appwork_chatter_conversation)
    message = build(:appwork_chatter_message, conversation: conversation)

    payloads = capture_broadcasts(conversation.to_gid_param) { message.save! }

    assert_equal 1, payloads.size
    assert_includes payloads.first, %(target="conversation_#{conversation.id}_messages")
    assert_includes payloads.first, %(id="message_#{message.id}")
  end

  test "replaces an edited message in its conversation's stream" do
    message = create(:appwork_chatter_message, content: "Draft")

    streams = capture_turbo_stream_broadcasts(message.conversation) { message.update!(content: "Draft, finished") }

    assert_equal 1, streams.size
    assert_equal "replace", streams.first["action"]
    assert_equal "message_#{message.id}", streams.first["target"]
    assert_includes streams.first.to_html, "Draft, finished"
  end

  test "reports a delivery failure, never raises it, and still announces the message" do
    conversation = create(:appwork_chatter_conversation)
    reported = []
    heard = []
    subscription = ActiveSupport::Notifications.subscribe("appwork_chatter.message.created") { |event| heard << event.payload }

    message = nil
    Turbo::StreamsChannel.stub(:broadcast_append_to, ->(*) { raise "cable down" }) do
      Rails.error.stub(:report, ->(error, **options) { reported << [ error, options ] }) do
        assert_nothing_raised { message = create(:appwork_chatter_message, conversation: conversation) }
      end
    end

    assert_predicate message, :persisted?
    assert_equal [ message.id ], heard.map { |payload| payload[:message_id] }
    assert_equal 1, reported.size
    assert_kind_of RuntimeError, reported.first.first
    assert reported.first.last[:handled]
  ensure
    ActiveSupport::Notifications.unsubscribe(subscription)
  end
end
