module Appwork
  module Chatter
    # Inherits the app's base controller (Partitia::Support.parent_controller, default
    # ::ApplicationController): chatter's screens render in the app's layout (partitia-ui's
    # shell, in an app cnfs new made) and run its filters, sign-in resolution included. Who is
    # talking: the request's actor (Partitia::Support::ActsForPrincipal), a Participant, else
    # the sign-in card.
    class ApplicationController < Partitia::Support.parent_controller.constantize
      include Partitia::Support::ActsForPrincipal
      # partitia_rate_limit <name>: the engine's named limits (lib/appwork/chatter.rb)
      include Partitia::Support::RateLimiting

      # How many messages a conversation screen shows at once: the newest, then "Earlier
      # messages" pages back
      PAGE_SIZE = 50

      before_action :require_principal

      helper_method :current_participant

      private

      # The acting participant: the actor
      def current_participant = current_actor

      # Only a Participant. An app whose actor isn't one (the model doesn't include
      # Appwork::Chatter::Participant) gets the sign-in card too, and a warning in the log
      # saying why, not a 500.
      def acting_principal?(actor)
        return true if actor.is_a?(Participant)

        if actor
          logger.warn("appwork-chatter: the actor, a #{actor.class.name}, isn't an Appwork::Chatter::Participant " \
                      "(extend the model with it: Partitia::Support.extend_model)")
        end
        false
      end

      def sign_in_page_title = t("appwork_chatter.navigation.messages")

      # A conversation the participant is in (403 for anyone else)
      def find_conversation(id)
        @conversation = Conversation.includes(memberships: :participant).find(id)
        head :forbidden unless @conversation.member?(current_participant)
      end

      # The conversation screen, with the message form holding `message` (blank, or the one
      # that failed to save): a page of its messages (params[:before], message_page)
      def conversation_view(message)
        messages, earlier = message_page(params[:before])
        Views::Conversations::Show.new(
          conversation: @conversation,
          title: @conversation.display_title(current_participant),
          messages: messages,
          message: message,
          earlier_path: (conversation_path(@conversation, before: messages.first.id) if earlier)
        )
      end

      # The newest PAGE_SIZE messages, or those before the message id `before` (a keyset, no
      # offset), oldest first; and whether there are earlier ones
      def message_page(before)
        scope = @conversation.messages.includes(:sender).reorder(id: :desc).limit(PAGE_SIZE + 1)
        scope = scope.where(id: ...before.to_i) if before.present?
        page = scope.to_a
        [ page.first(PAGE_SIZE).reverse, page.size > PAGE_SIZE ]
      end

      def participant_candidates
        Array(Appwork::Chatter.participant_candidates.call).reject { |participant| participant == current_participant }
      end
    end
  end
end
