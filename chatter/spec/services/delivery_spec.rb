require "rails_helper"

RSpec.describe Appwork::Chatter::Delivery do
  it "appends a new message to its conversation's stream when it is created" do
    conversation = create(:appwork_chatter_conversation)
    message = build(:appwork_chatter_message, conversation: conversation)

    expect { message.save! }.to have_broadcasted_to(conversation.to_gid_param).with { |payload|
      expect(payload).to include(%(target="conversation_#{conversation.id}_messages"), %(id="message_#{message.id}"))
    }
  end

  it "replaces an edited message in its conversation's stream" do
    message = create(:appwork_chatter_message, content: "Draft")

    expect { message.update!(content: "Draft, finished") }.to have_broadcasted_to(message.conversation.to_gid_param).with { |payload|
      expect(payload).to include(%(action="replace"), %(target="message_#{message.id}"), "Draft, finished")
    }
  end
end
