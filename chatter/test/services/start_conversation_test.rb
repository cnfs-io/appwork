require "test_helper"

class Appwork::Chatter::StartConversationTest < ActiveSupport::TestCase
  setup do
    @alice = create(:person, name: "Alice")
    @bob = create(:person, name: "Bob")
  end

  def start(**params) = Appwork::Chatter::StartConversation.call(**params)

  test "finds the direct conversation again rather than starting a second" do
    first = start(starter: @alice, kind: "direct", participant_gid: @bob.to_gid.to_s)
    again = start(starter: @bob, kind: "direct", participant_gid: @alice.to_gid.to_s)

    assert_equal first, again
  end

  test "accepts only participants, by GlobalID" do
    not_a_participant = Appwork::Chatter::Conversation.find_or_create_direct(@alice, @bob)

    conversation = start(starter: @alice, kind: "direct", participant_gid: not_a_participant.to_gid.to_s)

    refute_predicate conversation, :persisted?
    assert_equal [ "Choose someone to message." ], conversation.errors.full_messages
  end

  test "refuses a group without a name" do
    conversation = start(starter: @alice, kind: "group", member_gids: [ @bob.to_gid.to_s ], name: " ")

    refute_predicate conversation, :persisted?
    assert_predicate conversation.errors[:name], :present?
  end

  test "adds no one the starter may not pick (outside participant_candidates)" do
    outsider = create(:person, name: "Outsider")

    group = start(starter: @alice, kind: "group", name: "G", member_gids: [ @bob.to_gid.to_s, outsider.to_gid.to_s ],
                  candidates: [ @bob ])
    direct = start(starter: @alice, kind: "direct", participant_gid: outsider.to_gid.to_s, candidates: [ @bob ])

    assert_same_members [ @alice, @bob ], group.participants
    refute_predicate direct, :persisted?
  end

  test "refuses a GlobalID naming any other class, or none, without a 500" do
    %w[gid://dummy/Kernel/1 gid://dummy/NoSuchThing/1 gid://other/Person/1 not-a-gid].each do |gid|
      refute_predicate start(starter: @alice, kind: "direct", participant_gid: gid), :persisted?, gid
    end
  end
end
