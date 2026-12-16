module Appwork
  module Chatter
    # The seam the host mixes into any model that can take part in conversations.
    # The engine talks to participants only through this concern and the polymorphic
    # associations it declares — it never references a host model constant directly.
    module Participant
      extend ActiveSupport::Concern

      included do
        has_many :memberships,
          as: :participant,
          class_name: "Appwork::Chatter::Membership",
          dependent: :destroy

        has_many :conversations,
          through: :memberships,
          class_name: "Appwork::Chatter::Conversation"

        # Deleting a participant keeps what they said in others' conversations, from a
        # former participant
        has_many :sent_messages,
          as: :sender,
          class_name: "Appwork::Chatter::Message",
          dependent: :nullify
      end

      # Name shown in the engine's views: the model's name, else its email, else
      # "<Model> #<id>". A host overrides it to show something else.
      def chatter_display_name
        %i[name email].each do |attribute|
          value = public_send(attribute) if respond_to?(attribute)
          return value.to_s if value.present?
        end
        "#{model_name.human} ##{id}"
      end
    end
  end
end
