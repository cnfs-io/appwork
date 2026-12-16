require "test_helper"

class Appwork::Chatter::ConversationsTest < ActionDispatch::IntegrationTest
  setup do
    @alice = create(:person, name: "Alice")
    @bob = create(:person, name: "Bob")
  end

  def page = Nokogiri::HTML(response.body)

  # GET /chatter, signed out

  test "signed out: asks to sign in, in the host's layout, with 401" do
    get "/chatter"

    assert_response :unauthorized
    assert page.at("[data-shell=brand]") # the host's shell around it
    assert page.at("[data-sign-in-required]") # partitia-ui's card, through partitia-support's require_principal
    assert_nil page.at("a[data-shell-nav=messages]") # not a participant: no menu item
  end

  test "signed out: links the host's sign-in when Partitia::Support.sign_in_path gives one" do
    Partitia::Support.sign_in_path = ->(_controller) { "/auth/login" }

    get "/chatter"

    assert_equal "false", page.at("a[href='/auth/login']")["data-turbo"]
  ensure
    Partitia::Support.sign_in_path = nil
  end

  test "a host user that isn't a Participant gets the sign-in card, not a 500" do
    Partitia::Support.current_actor = ->(_controller) { Object.new }

    get "/chatter"

    assert_response :unauthorized
  ensure
    Partitia::Support.current_actor = nil
  end

  # GET /chatter/conversations

  test "lists the participant's conversations in the shell, the newest first, with their last message" do
    older = Appwork::Chatter::Conversation.find_or_create_direct(@alice, @bob)
    create(:appwork_chatter_message, conversation: older, sender: @bob, content: "Morning")
    carol = create(:person, name: "Carol")
    newer = Appwork::Chatter::StartConversation.call(starter: @alice, kind: "group", name: "Project", member_gids: [ carol.to_gid.to_s ])
    sign_in @alice

    get "/chatter/conversations"

    assert_response :ok
    rows = page.css("#conversations li")

    assert_equal [ "conversation_#{newer.id}", "conversation_#{older.id}" ], rows.map { |row| row["id"] }
    [ "Bob", "Bob: Morning" ].each { |text| assert_includes rows.last.text, text }
    [ "Project", "Group · 2", "No messages yet" ].each { |text| assert_includes rows.first.text, text }
    assert_equal "page", page.at("a[data-shell-nav=messages]")["aria-current"] # the shell's menu
    assert_equal "Messages", page.at("title").text
  end

  test "offers the candidates (not the participant) to start a direct message or a group with" do
    sign_in @alice

    get "/chatter/conversations"

    options = page.css("#new_direct select[name=participant_gid] option").map(&:text)

    assert_includes options, "Bob"
    refute_includes options, "Alice"
    assert_equal [ @bob.to_gid.to_s ], page.css("#new_group input[name='member_gids[]']").map { |input| input["value"] }
  end

  test "says there is no one else to message when there are no candidates" do
    @bob.destroy
    sign_in @alice

    get "/chatter/conversations"

    assert_nil page.at("#new_direct")
    assert_includes page.text, "No one else to message yet."
  end

  # GET /chatter/conversations/:id

  test "lets a member view the conversation, subscribed to its stream" do
    conversation = Appwork::Chatter::Conversation.find_or_create_direct(@alice, @bob)
    message = create(:appwork_chatter_message, conversation: conversation, sender: @alice, content: "Hello Bob")
    sign_in @alice

    get "/chatter/conversations/#{conversation.id}"

    assert_response :ok
    assert_equal "Bob", page.at("h1").text
    list = page.at("#conversation_#{conversation.id}_messages")

    assert_equal "Hello Bob", list.at("#message_#{message.id} [data-chatter=content]").text
    assert_predicate page.at("turbo-cable-stream-source")["signed-stream-name"], :present?
    assert_equal "/chatter/conversations/#{conversation.id}/messages", page.at("form#new_message")["action"]
  end

  test "shows the newest page of messages, and pages back to earlier ones" do
    conversation = Appwork::Chatter::Conversation.find_or_create_direct(@alice, @bob)
    first, second, third = %w[One Two Three].map { |content| create(:appwork_chatter_message, conversation: conversation, sender: @bob, content: content) }
    sign_in @alice

    stub_const(Appwork::Chatter::ApplicationController, :PAGE_SIZE, 2) do
      get "/chatter/conversations/#{conversation.id}"

      assert_equal [ "message_#{second.id}", "message_#{third.id}" ], page.css("[data-chatter=message]").map { |m| m["id"] }
      get page.at("[data-chatter=earlier]")["href"]

      assert_equal [ "message_#{first.id}" ], page.css("[data-chatter=message]").map { |m| m["id"] }
      assert_nil page.at("[data-chatter=earlier]")
    end
  end

  test "shows a deleted participant's messages from a former participant" do
    carol = create(:person, name: "Carol")
    group = Appwork::Chatter::StartConversation.call(starter: @alice, kind: "group", name: "G", member_gids: [ carol.to_gid.to_s ])
    create(:appwork_chatter_message, conversation: group, sender: carol, content: "Bye")
    carol.destroy
    sign_in @alice

    get "/chatter/conversations/#{group.id}"

    [ "Former participant", "Bye" ].each { |text| assert_includes page.at("[data-chatter=message]").text, text }
    get "/chatter/conversations"

    assert_includes page.at("#conversation_#{group.id}").text, "Former participant: Bye"
  end

  test "forbids a non-member from viewing the conversation" do
    conversation = Appwork::Chatter::Conversation.find_or_create_direct(@alice, @bob)
    sign_in create(:person, name: "Carol")

    get "/chatter/conversations/#{conversation.id}"

    assert_response :forbidden
  end

  # POST /chatter/conversations

  test "finds or creates a direct conversation" do
    sign_in @alice

    assert_difference -> { Appwork::Chatter::Conversation.count }, 1 do
      post "/chatter/conversations", params: { kind: "direct", participant_gid: @bob.to_gid.to_s }
    end

    conversation = Appwork::Chatter::Conversation.last

    assert_predicate conversation, :direct?
    assert_same_members [ @alice, @bob ], conversation.participants
    assert_redirected_to "/chatter/conversations/#{conversation.id}"
    assert_response :see_other
  end

  test "creates a group with the creator as owner" do
    carol = create(:person, name: "Carol")
    sign_in @alice

    post "/chatter/conversations", params: {
      kind: "group", name: "Project", member_gids: [ @bob.to_gid.to_s, carol.to_gid.to_s ]
    }

    conversation = Appwork::Chatter::Conversation.last

    assert_predicate conversation, :group?
    assert_equal "Project", conversation.name
    assert_same_members [ @alice, @bob, carol ], conversation.participants
    assert_predicate conversation.memberships.find_by(participant: @alice), :owner?
  end

  test "goes back to the list with the reason when nobody was chosen" do
    sign_in @alice

    assert_no_difference -> { Appwork::Chatter::Conversation.count } do
      post "/chatter/conversations", params: { kind: "direct", participant_gid: "" }
    end

    assert_redirected_to "/chatter/conversations"
    follow_redirect!

    assert_equal "Choose someone to message.", page.at("#alert").text
  end
end
