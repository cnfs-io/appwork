require "test_helper"

class Appwork::Chatter::MembershipTest < ActiveSupport::TestCase
  test "forbids duplicate participant memberships in a conversation" do
    person = create(:person)
    conversation = create(:appwork_chatter_conversation)
    create(:appwork_chatter_membership, conversation: conversation, participant: person)

    duplicate = build(:appwork_chatter_membership, conversation: conversation, participant: person)

    refute_predicate duplicate, :valid?
  end

  test "allows the same participant in different conversations" do
    person = create(:person)
    create(:appwork_chatter_membership, participant: person)

    other = build(:appwork_chatter_membership, participant: person)

    assert_predicate other, :valid?
  end

  test "treats different participant types with the same id as distinct" do
    conversation = create(:appwork_chatter_conversation)
    person = create(:person)
    agent = create(:agent)

    create(:appwork_chatter_membership, conversation: conversation, participant: person)
    other = build(:appwork_chatter_membership, conversation: conversation, participant: agent)

    assert_predicate other, :valid?
  end
end
