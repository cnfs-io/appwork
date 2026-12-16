module Appwork
  module Chatter
    class Message < ApplicationRecord
      include Partitia::Support::Instrumentable

      # touch: the inbox lists the most recently active conversation first
      belongs_to :conversation, touch: true
      belongs_to :sender, polymorphic: true

      validates :content, presence: true

      default_scope { order(:created_at) }

      # Real-time delivery: every saved message is appended to its conversation's stream for
      # all subscribers (the show screen's turbo_stream_from), sender included. Then the host
      # hears of it: "appwork_chatter.message.created" (ActiveSupport::Notifications, the
      # family's Instrumentable name, so partitia-telemetry makes it a span), payload
      # message_id, conversation_id and sender (a GlobalID), e.g. to have a non-human
      # participant answer
      after_create_commit do
        Delivery.call(self)
        instrument(:created, message_id: id, conversation_id: conversation_id, sender: sender.to_gid_param)
      end

      # An edited message (its content: a participant correcting it, or a reply written as it
      # streams in) replaces itself in every open copy of the conversation
      after_update_commit { Delivery.replace(self) }

      # Hosts extend this model here (Partitia::Support.extend_model, support D9): always the
      # last statement
      extension_point
    end
  end
end
