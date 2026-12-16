require "rails_helper"

# chatter's models a host may extend (support D9), and the dummy host's extension of
# Conversation (spec/dummy/config/initializers/extensions.rb)
RSpec.describe "chatter extension points" do
  it "is Conversation and Message, Conversation carrying the host's module" do
    expect(Appwork::Chatter::Conversation.extension_point?).to be(true)
    expect(Appwork::Chatter::Message.extension_point?).to be(true)
    expect(Appwork::Chatter::Conversation.include?(ConversationExtension)).to be(true)
    expect(Partitia::Support::Extensions.verify!).to be(true)
  end

  it "gives the host's scope and method" do
    conversation = create(:appwork_chatter_conversation, name: "Ops crew")

    expect(conversation.headline).to eq("OPS CREW")
    expect(Appwork::Chatter::Conversation.named_like("crew")).to eq([ conversation ])
  end
end
