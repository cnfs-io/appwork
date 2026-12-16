require "rails_helper"

RSpec.describe "Appwork::Chatter::Messages", type: :request do
  let(:alice) { create(:person, name: "Alice") }
  let(:bob) { create(:person, name: "Bob") }
  let(:conversation) { Appwork::Chatter::Conversation.find_or_create_direct(alice, bob) }

  describe "POST /chatter/conversations/:conversation_id/messages" do
    it "persists a message sent by a member and goes back to the conversation (303)" do
      sign_in alice

      expect {
        post "/chatter/conversations/#{conversation.id}/messages",
          params: { message: { content: "Hi Bob" } }
      }.to change(conversation.messages, :count).by(1)

      message = conversation.messages.last
      expect(message.content).to eq("Hi Bob")
      expect(message.sender).to eq(alice)
      expect(response).to redirect_to("/chatter/conversations/#{conversation.id}")
      expect(response).to have_http_status(:see_other)
    end

    it "answers 422 with the conversation and the form's error for a blank message" do
      sign_in alice

      post "/chatter/conversations/#{conversation.id}/messages", params: { message: { content: "" } }

      expect(response).to have_http_status(:unprocessable_content)
      page = Nokogiri::HTML(response.body)
      expect(page.at("#message_content")["aria-invalid"]).to eq("true")
      expect(page.at("#message_content_error").text).to eq("Can't be blank")
    end

    it "forbids a non-member from posting" do
      sign_in create(:person, name: "Carol")

      expect {
        post "/chatter/conversations/#{conversation.id}/messages",
          params: { message: { content: "intruding" } }
      }.not_to change(Appwork::Chatter::Message, :count)

      expect(response).to have_http_status(:forbidden)
    end

    it "broadcasts the message to the conversation's stream, as the list renders it" do
      sign_in alice

      # turbo_stream_from @conversation subscribes to its to_gid_param stream
      expect {
        post "/chatter/conversations/#{conversation.id}/messages",
          params: { message: { content: "Broadcasted" } }
      }.to have_broadcasted_to(conversation.to_gid_param).with { |payload|
        stream = Nokogiri::HTML.fragment(payload)
        expect(stream.at("turbo-stream")["action"]).to eq("append")
        expect(stream.at("turbo-stream")["target"]).to eq("conversation_#{conversation.id}_messages")
        expect(stream.at("template [data-chatter=content]").text).to eq("Broadcasted")
      }
    end
  end

  it "answers 400 to a scalar message" do
    sign_in alice

    post "/chatter/conversations/#{conversation.id}/messages", params: { message: "oops" }

    expect(response).to have_http_status(:bad_request)
    expect(conversation.messages.count).to eq(0)
  end
end
