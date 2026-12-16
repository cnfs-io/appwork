module Appwork
  module Chatter
    # Inherits the host's base controller (Appwork::Chatter.parent_controller, default
    # ::ApplicationController): chatter's screens render in the host's layout (partitia-ui's
    # shell, in an app cnfs new made) and run the host's filters, sign-in resolution included.
    class ApplicationController < Appwork::Chatter.parent_controller.constantize
      before_action :require_participant

      helper_method :current_participant

      private

      # The acting participant, from the host (Appwork::Chatter.current_participant)
      def current_participant
        return @current_participant if defined?(@current_participant)

        @current_participant = Appwork::Chatter.current_participant.call(self)
      end

      # A participant, or the sign-in card. A host whose current user isn't a Participant (the
      # model doesn't include Appwork::Chatter::Participant) gets the card too, and a warning
      # in the log saying why, not a 500.
      def require_participant
        return if current_participant.is_a?(Participant)

        if current_participant
          logger.warn("appwork-chatter: the current participant, a #{current_participant.class.name}, isn't an " \
                      "Appwork::Chatter::Participant (include it in the model, or set Appwork::Chatter.current_participant)")
        end
        render Views::Participants::Missing.new(sign_in_path: Appwork::Chatter.sign_in_path&.call(self)), status: :unauthorized
      end

      # A conversation the participant is in (403 for anyone else)
      def find_conversation(id)
        @conversation = Conversation.includes(memberships: :participant).find(id)
        head :forbidden unless @conversation.member?(current_participant)
      end

      # The conversation screen, with the message form holding `message` (blank, or the one
      # that failed to save)
      def conversation_view(message)
        Views::Conversations::Show.new(
          conversation: @conversation,
          title: @conversation.display_title(current_participant),
          messages: @conversation.messages.includes(:sender).to_a,
          message: message
        )
      end

      def participant_candidates
        Array(Appwork::Chatter.participant_candidates.call).reject { |participant| participant == current_participant }
      end
    end
  end
end
