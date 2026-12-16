require "rails_helper"

RSpec.describe "Appwork::Chatter::Conversations", type: :request do
  let(:alice) { create(:person, name: "Alice") }
  let(:bob) { create(:person, name: "Bob") }

  def page = Nokogiri::HTML(response.body)

  describe "GET /chatter (signed out)" do
    it "asks to sign in, in the host's layout, with 401" do
      get "/chatter"

      expect(response).to have_http_status(:unauthorized)
      expect(page.at("[data-shell=brand]")).to be_present # the host's shell around it
      expect(page.text).to include("Sign in to see your messages")
      expect(page.at("a[data-shell-nav=messages]")).to be_nil # not a participant: no menu item
    end

    it "links the host's sign-in when Appwork::Chatter.sign_in_path gives one" do
      Appwork::Chatter.sign_in_path = ->(_controller) { "/auth/login" }

      get "/chatter"

      expect(page.at("a[href='/auth/login']")["data-turbo"]).to eq("false")
    ensure
      Appwork::Chatter.sign_in_path = nil
    end
  end

  describe "a host user that isn't a Participant" do
    it "gets the sign-in card, not a 500" do
      Appwork::Chatter.current_participant = ->(_controller) { Object.new }

      get "/chatter"

      expect(response).to have_http_status(:unauthorized)
    ensure
      Appwork::Chatter.current_participant = nil
    end
  end

  describe "GET /chatter/conversations" do
    it "lists the participant's conversations in the shell, the newest first, with their last message" do
      older = Appwork::Chatter::Conversation.find_or_create_direct(alice, bob)
      create(:appwork_chatter_message, conversation: older, sender: bob, content: "Morning")
      carol = create(:person, name: "Carol")
      newer = Appwork::Chatter::StartConversation.call(starter: alice, kind: "group", name: "Project", member_gids: [ carol.to_gid.to_s ])
      sign_in alice

      get "/chatter/conversations"

      expect(response).to have_http_status(:ok)
      rows = page.css("#conversations li")
      expect(rows.map { |row| row["id"] }).to eq([ "conversation_#{newer.id}", "conversation_#{older.id}" ])
      expect(rows.last.text).to include("Bob", "Bob: Morning")
      expect(rows.first.text).to include("Project", "Group · 2", "No messages yet")
      expect(page.at("a[data-shell-nav=messages]")["aria-current"]).to eq("page") # the shell's menu
      expect(page.at("title").text).to eq("Messages")
    end

    it "offers the candidates (not the participant) to start a direct message or a group with" do
      bob
      sign_in alice

      get "/chatter/conversations"

      options = page.css("#new_direct select[name=participant_gid] option").map(&:text)
      expect(options).to include("Bob")
      expect(options).not_to include("Alice")
      expect(page.css("#new_group input[name='member_gids[]']").map { |input| input["value"] }).to eq([ bob.to_gid.to_s ])
    end
  end

  describe "GET /chatter/conversations/:id" do
    it "lets a member view the conversation, subscribed to its stream" do
      conversation = Appwork::Chatter::Conversation.find_or_create_direct(alice, bob)
      message = create(:appwork_chatter_message, conversation: conversation, sender: alice, content: "Hello Bob")
      sign_in alice

      get "/chatter/conversations/#{conversation.id}"

      expect(response).to have_http_status(:ok)
      expect(page.at("h1").text).to eq("Bob")
      list = page.at("#conversation_#{conversation.id}_messages")
      expect(list.at("#message_#{message.id} [data-chatter=content]").text).to eq("Hello Bob")
      expect(page.at("turbo-cable-stream-source")["signed-stream-name"]).to be_present
      expect(page.at("form#new_message")["action"]).to eq("/chatter/conversations/#{conversation.id}/messages")
    end

    it "shows the newest page of messages, and pages back to earlier ones" do
      stub_const("Appwork::Chatter::ApplicationController::PAGE_SIZE", 2)
      conversation = Appwork::Chatter::Conversation.find_or_create_direct(alice, bob)
      first, second, third = %w[One Two Three].map { |content| create(:appwork_chatter_message, conversation: conversation, sender: bob, content: content) }
      sign_in alice

      get "/chatter/conversations/#{conversation.id}"

      expect(page.css("[data-chatter=message]").map { |m| m["id"] }).to eq([ "message_#{second.id}", "message_#{third.id}" ])
      get page.at("[data-chatter=earlier]")["href"]

      expect(page.css("[data-chatter=message]").map { |m| m["id"] }).to eq([ "message_#{first.id}" ])
      expect(page.at("[data-chatter=earlier]")).to be_nil
    end

    it "shows a deleted participant's messages from a former participant" do
      carol = create(:person, name: "Carol")
      group = Appwork::Chatter::StartConversation.call(starter: alice, kind: "group", name: "G", member_gids: [ carol.to_gid.to_s ])
      create(:appwork_chatter_message, conversation: group, sender: carol, content: "Bye")
      carol.destroy
      sign_in alice

      get "/chatter/conversations/#{group.id}"

      expect(page.at("[data-chatter=message]").text).to include("Former participant", "Bye")
      get "/chatter/conversations"
      expect(page.at("#conversation_#{group.id}").text).to include("Former participant: Bye")
    end

    it "forbids a non-member from viewing the conversation" do
      conversation = Appwork::Chatter::Conversation.find_or_create_direct(alice, bob)
      sign_in create(:person, name: "Carol")

      get "/chatter/conversations/#{conversation.id}"

      expect(response).to have_http_status(:forbidden)
    end
  end

  describe "POST /chatter/conversations" do
    it "finds or creates a direct conversation" do
      sign_in alice

      expect {
        post "/chatter/conversations", params: { kind: "direct", participant_gid: bob.to_gid.to_s }
      }.to change(Appwork::Chatter::Conversation, :count).by(1)

      conversation = Appwork::Chatter::Conversation.last
      expect(conversation).to be_direct
      expect(conversation.participants).to contain_exactly(alice, bob)
      expect(response).to redirect_to("/chatter/conversations/#{conversation.id}")
      expect(response).to have_http_status(:see_other)
    end

    it "creates a group with the creator as owner" do
      carol = create(:person, name: "Carol")
      sign_in alice

      post "/chatter/conversations", params: {
        kind: "group", name: "Project", member_gids: [ bob.to_gid.to_s, carol.to_gid.to_s ]
      }

      conversation = Appwork::Chatter::Conversation.last
      expect(conversation).to be_group
      expect(conversation.name).to eq("Project")
      expect(conversation.participants).to contain_exactly(alice, bob, carol)
      expect(conversation.memberships.find_by(participant: alice)).to be_owner
    end

    it "goes back to the list with the reason when nobody was chosen" do
      sign_in alice

      expect {
        post "/chatter/conversations", params: { kind: "direct", participant_gid: "" }
      }.not_to change(Appwork::Chatter::Conversation, :count)

      expect(response).to redirect_to("/chatter/conversations")
      follow_redirect!
      expect(page.at("#alert").text).to eq("Choose someone to message.")
    end
  end
end
