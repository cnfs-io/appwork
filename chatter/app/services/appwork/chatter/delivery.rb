module Appwork
  module Chatter
    # Appends a new message to its conversation's Turbo Stream, rendered by the same component
    # the show screen lists messages with, and replaces an edited one in place (the component's
    # id is the message's dom_id). Synchronous (no job): in development the host's Action Cable
    # adapter is usually async, in-process, which a job in another process could not reach.
    # Without turbo-rails in the host it does nothing (the page shows the message on its next
    # load).
    #
    # Best effort: the message is saved before it is delivered, so a failure (the cable
    # adapter down, a render error) is reported to Rails.error and swallowed. Raising would
    # fail a request whose message is already kept, and the sender's retry would duplicate it.
    class Delivery
      def self.call(message)
        deliver(message) do
          Turbo::StreamsChannel.broadcast_append_to(
            message.conversation,
            target: message.conversation.messages_target,
            renderable: MessageItem.new(message: message),
            layout: false
          )
        end
      end

      def self.replace(message)
        deliver(message) do
          Turbo::StreamsChannel.broadcast_replace_to(
            message.conversation,
            target: ActionView::RecordIdentifier.dom_id(message),
            renderable: MessageItem.new(message: message),
            layout: false
          )
        end
      end

      def self.deliver(message)
        return unless defined?(Turbo::StreamsChannel)

        yield
      rescue StandardError => e
        Rails.error.report(e, handled: true, source: "appwork_chatter.delivery",
                              context: { message_id: message.id, conversation_id: message.conversation_id })
        nil
      end
      private_class_method :deliver
    end
  end
end
