require "test_helper"

class Appwork::Chatter::ConversationTest < ActiveSupport::TestCase
  Conversation = Appwork::Chatter::Conversation

  test "requires a name for group conversations" do
    conversation = build(:appwork_chatter_conversation, kind: :group, name: nil)

    refute_predicate conversation, :valid?
    assert_predicate conversation.errors[:name], :present?
  end

  test "requires exactly two members for a direct conversation" do
    conversation = build(:appwork_chatter_conversation, :direct)
    conversation.memberships.build(participant: create(:person))

    refute_predicate conversation, :valid?
    assert_predicate conversation.errors[:base], :present?
  end

  test ".find_or_create_direct creates a direct conversation between two heterogeneous participants" do
    person = create(:person)
    agent = create(:agent)

    conversation = Conversation.find_or_create_direct(person, agent)

    assert_predicate conversation, :direct?
    assert_same_members [ person, agent ], conversation.memberships.map(&:participant)
  end

  test ".find_or_create_direct returns the existing conversation regardless of argument order" do
    person = create(:person)
    agent = create(:agent)

    first = Conversation.find_or_create_direct(person, agent)
    second = Conversation.find_or_create_direct(agent, person)

    assert_equal first, second
    assert_equal 1, Conversation.where(kind: :direct).count
  end

  test ".find_or_create_direct keeps one per pair in the database too (a race makes one)" do
    person = create(:person)
    agent = create(:agent)
    first = Conversation.find_or_create_direct(person, agent)

    second = Conversation.new(kind: :direct)
    second.memberships.build(participant: agent)
    second.memberships.build(participant: person)

    assert_equal "Agent:#{agent.id}|Person:#{person.id}", first.direct_key
    assert_raises(ActiveRecord::RecordNotUnique) { second.save! }
  end

  test ".find_or_create_direct finds the other's when a concurrent create wins" do
    person = create(:person)
    agent = create(:agent)
    winner = Conversation.find_or_create_direct(person, agent)
    answers = [ nil, winner ]

    Conversation.stub(:direct_between, ->(*) { answers.size > 1 ? answers.shift : answers.first }) do
      assert_equal winner, Conversation.find_or_create_direct(agent, person)
    end
  end

  test ".find_or_create_direct does not collide with a third participant's direct conversations" do
    alice = create(:person)
    bob = create(:person)
    carol = create(:person)

    ab = Conversation.find_or_create_direct(alice, bob)
    ac = Conversation.find_or_create_direct(alice, carol)

    refute_equal ab, ac
    assert_equal 2, Conversation.where(kind: :direct).count
  end
end
