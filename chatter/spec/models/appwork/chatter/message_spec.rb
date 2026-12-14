require "rails_helper"

module Appwork
  module Chatter
    RSpec.describe Message, type: :model do
      it "requires content" do
        message = build(:appwork_chatter_message, content: nil)
        expect(message).not_to be_valid
      end

      it "orders by creation time by default" do
        conversation = create(:appwork_chatter_conversation)
        older = create(:appwork_chatter_message, conversation: conversation, created_at: 2.hours.ago)
        newer = create(:appwork_chatter_message, conversation: conversation, created_at: 1.hour.ago)

        expect(conversation.messages.to_a).to eq([ older, newer ])
      end

      it "announces a created message (partitia_appwork.message.created), after its commit" do
        heard = []
        subscriber = ActiveSupport::Notifications.subscribe("partitia_appwork.message.created") { |event| heard << event.payload }

        message = create(:appwork_chatter_message)
        message.update!(content: "Edited")

        expect(heard).to eq([ { message_id: message.id, conversation_id: message.conversation_id, sender: message.sender.to_gid_param } ])
      ensure
        ActiveSupport::Notifications.unsubscribe(subscriber)
      end
    end
  end
end
