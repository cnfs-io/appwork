module Appwork
  module Chatter
    class Message < ApplicationRecord
      include Partitia::Support::Instrumentable

      # touch: the inbox lists the most recently active conversation first
      belongs_to :conversation, touch: true
      # Nil once the sender is deleted (Participant nullifies): their words stay in the
      # conversation, from a former participant. A new message needs one.
      belongs_to :sender, polymorphic: true, optional: true

      validates :content, presence: true
      validates :sender, presence: true, on: :create

      # Oldest first, as a conversation reads (Conversation#messages is in this order)
      scope :chronological, -> { order(:created_at, :id) }

      # The host hears of every saved message first: "appwork_chatter.message.created"
      # (ActiveSupport::Notifications, the family's Instrumentable name, so partitia-telemetry
      # makes it a span), payload message_id, conversation_id and sender (a GlobalID), e.g. to
      # have a non-human participant answer. Then real-time delivery appends it to its
      # conversation's stream for all subscribers (the show screen's turbo_stream_from), sender
      # included: best effort, so a delivery failure is reported, never raised (Delivery)
      after_create_commit do
        instrument(:created, message_id: id, conversation_id: conversation_id, sender: sender&.to_gid_param)
        Delivery.call(self)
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
