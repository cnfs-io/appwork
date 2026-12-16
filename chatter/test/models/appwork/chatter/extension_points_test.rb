require "test_helper"

# chatter's models a host may extend (support D9), and the dummy host's extension of
# Conversation (test/dummy/config/initializers/extensions.rb)
class Appwork::Chatter::ExtensionPointsTest < ActiveSupport::TestCase
  test "is Conversation and Message, Conversation carrying the host's module" do
    assert_predicate Appwork::Chatter::Conversation, :extension_point?
    assert_predicate Appwork::Chatter::Message, :extension_point?
    assert_includes Appwork::Chatter::Conversation.ancestors, ConversationExtension
    assert Partitia::Support::Extensions.verify!
  end

  test "gives the host's scope and method" do
    conversation = create(:appwork_chatter_conversation, name: "Ops crew")

    assert_equal "OPS CREW", conversation.headline
    assert_equal [ conversation ], Appwork::Chatter::Conversation.named_like("crew").to_a
  end
end
