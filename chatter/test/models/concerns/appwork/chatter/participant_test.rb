require "test_helper"

class Appwork::Chatter::ParticipantTest < ActiveSupport::TestCase
  # Each participant class in the dummy (a Person and an Agent) behaves as a chatter participant
  %i[person agent].each do |factory|
    test "#{factory}: exposes conversations through memberships" do
      participant = create(factory)
      conversation = create(:appwork_chatter_conversation)
      create(:appwork_chatter_membership, conversation: conversation, participant: participant)

      assert_includes participant.conversations, conversation
    end

    test "#{factory}: exposes sent messages polymorphically" do
      participant = create(factory)
      conversation = create(:appwork_chatter_conversation)
      create(:appwork_chatter_membership, conversation: conversation, participant: participant)
      message = create(:appwork_chatter_message, conversation: conversation, sender: participant)

      assert_includes participant.sent_messages, message
    end

    test "#{factory}: provides a display name" do
      assert_predicate create(factory).chatter_display_name, :present?
    end
  end

  test "lets host models override chatter_display_name" do
    assert_equal "Ada", create(:person, name: "Ada").chatter_display_name
  end
end
