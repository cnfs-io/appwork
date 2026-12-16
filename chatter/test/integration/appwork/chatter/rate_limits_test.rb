require "test_helper"

# Sending a message and starting a conversation are rate limited (partitia-support's named
# limits). The dummy's cache store never counts, so its count is stubbed past the limit
# (controllers share the store).
class Appwork::Chatter::RateLimitsTest < ActionDispatch::IntegrationTest
  test "answers 429 past them, and only on the limited actions" do
    alice = create(:person, name: "Alice")
    bob = create(:person, name: "Bob")
    conversation = Appwork::Chatter::Conversation.find_or_create_direct(alice, bob)
    sign_in alice

    Appwork::Chatter::ApplicationController.cache_store.stub(:increment, 10_000) do
      post "/chatter/conversations/#{conversation.id}/messages", params: { message: { content: "Hi" } }

      assert_response :too_many_requests
      post "/chatter/conversations", params: { kind: "direct", participant_gid: bob.to_gid.to_s }

      assert_response :too_many_requests

      get "/chatter/conversations/#{conversation.id}"

      assert_response :ok
    end
    assert_equal 0, conversation.messages.count
  end
end
