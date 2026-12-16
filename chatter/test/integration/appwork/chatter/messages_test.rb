require "test_helper"

class Appwork::Chatter::MessagesTest < ActionDispatch::IntegrationTest
  include Turbo::Broadcastable::TestHelper

  setup do
    @alice = create(:person, name: "Alice")
    @bob = create(:person, name: "Bob")
    @conversation = Appwork::Chatter::Conversation.find_or_create_direct(@alice, @bob)
  end

  def messages_path = "/chatter/conversations/#{@conversation.id}/messages"

  test "persists a message sent by a member and goes back to the conversation (303)" do
    sign_in @alice

    assert_difference -> { @conversation.messages.count }, 1 do
      post messages_path, params: { message: { content: "Hi Bob" } }
    end

    message = @conversation.messages.last

    assert_equal "Hi Bob", message.content
    assert_equal @alice, message.sender
    assert_redirected_to "/chatter/conversations/#{@conversation.id}"
    assert_response :see_other
  end

  test "answers 422 with the conversation and the form's error for a blank message" do
    sign_in @alice

    post messages_path, params: { message: { content: "" } }

    assert_response :unprocessable_content
    page = Nokogiri::HTML(response.body)

    assert_equal "true", page.at("#message_content")["aria-invalid"]
    assert_equal "Can't be blank", page.at("#message_content_error").text
  end

  test "forbids a non-member from posting" do
    sign_in create(:person, name: "Carol")

    assert_no_difference -> { Appwork::Chatter::Message.count } do
      post messages_path, params: { message: { content: "intruding" } }
    end

    assert_response :forbidden
  end

  test "broadcasts the message to the conversation's stream, as the list renders it" do
    sign_in @alice

    # turbo_stream_from @conversation subscribes to its to_gid_param stream
    streams = capture_turbo_stream_broadcasts(@conversation.to_gid_param) do
      post messages_path, params: { message: { content: "Broadcasted" } }
    end

    assert_equal 1, streams.size
    assert_equal "append", streams.first["action"]
    assert_equal "conversation_#{@conversation.id}_messages", streams.first["target"]
    assert_equal "Broadcasted", streams.first.at("template [data-chatter=content]").text
  end

  test "answers 400 to a scalar message" do
    sign_in @alice

    post messages_path, params: { message: "oops" }

    assert_response :bad_request
    assert_equal 0, @conversation.messages.count
  end
end
