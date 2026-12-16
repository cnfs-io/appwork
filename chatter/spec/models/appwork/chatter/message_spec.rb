require "rails_helper"

module Appwork
  module Chatter
    RSpec.describe Message, type: :model do
      it "requires content" do
        message = build(:appwork_chatter_message, content: nil)
        expect(message).not_to be_valid
      end

      it "is listed oldest first by its conversation, with no default scope" do
        conversation = create(:appwork_chatter_conversation)
        newer = create(:appwork_chatter_message, conversation: conversation, created_at: 1.hour.ago)
        older = create(:appwork_chatter_message, conversation: conversation, created_at: 2.hours.ago)

        expect(conversation.messages.to_a).to eq([ older, newer ])
        expect(Message.all.to_sql).not_to include("ORDER BY")
      end

      it "needs a sender when sent, and outlives a deleted one" do
        expect(build(:appwork_chatter_message, sender: nil)).not_to be_valid

        message = create(:appwork_chatter_message)
        message.sender.destroy

        expect(message.reload).to have_attributes(sender: nil, content: be_present)
        expect(message).to be_valid
      end

      it "announces a created message (appwork_chatter.message.created), after its commit" do
        heard = []
        subscriber = ActiveSupport::Notifications.subscribe("appwork_chatter.message.created") { |event| heard << event.payload }

        message = create(:appwork_chatter_message)
        message.update!(content: "Edited")

        expect(heard).to eq([ { message_id: message.id, conversation_id: message.conversation_id, sender: message.sender.to_gid_param } ])
      ensure
        ActiveSupport::Notifications.unsubscribe(subscriber)
      end
    end
  end
end
