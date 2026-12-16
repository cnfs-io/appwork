require "rails_helper"

# Sending a message and starting a conversation are rate limited (partitia-support's named
# limits). The dummy's cache store never counts, so its count is stubbed past the limit (controllers share the store).
RSpec.describe "chatter's rate limits", type: :request do
  let(:alice) { create(:person, name: "Alice") }
  let(:bob) { create(:person, name: "Bob") }

  it "answers 429 past them, and only on the limited actions" do
    conversation = Appwork::Chatter::Conversation.find_or_create_direct(alice, bob)
    sign_in alice
    allow(Appwork::Chatter::ApplicationController.cache_store).to receive(:increment).and_return(10_000)

    post "/chatter/conversations/#{conversation.id}/messages", params: { message: { content: "Hi" } }
    expect(response).to have_http_status(:too_many_requests)
    post "/chatter/conversations", params: { kind: "direct", participant_gid: bob.to_gid.to_s }
    expect(response).to have_http_status(:too_many_requests)

    get "/chatter/conversations/#{conversation.id}"
    expect(response).to have_http_status(:ok)
    expect(conversation.messages.count).to eq(0)
  end
end
