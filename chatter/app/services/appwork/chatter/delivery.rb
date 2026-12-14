module Appwork
  module Chatter
    # Appends a new message to its conversation's Turbo Stream, rendered by the same component
    # the show screen lists messages with, and replaces an edited one in place (the component's
    # id is the message's dom_id). Synchronous (no job): in development the host's Action Cable
    # adapter is usually async, in-process, which a job in another process could not reach.
    # Without turbo-rails in the host it does nothing (the page shows the message on its next
    # load).
    class Delivery
      def self.call(message)
        return unless defined?(Turbo::StreamsChannel)

        Turbo::StreamsChannel.broadcast_append_to(
          message.conversation,
          target: message.conversation.messages_target,
          renderable: MessageItem.new(message: message),
          layout: false
        )
      end

      def self.replace(message)
        return unless defined?(Turbo::StreamsChannel)

        Turbo::StreamsChannel.broadcast_replace_to(
          message.conversation,
          target: ActionView::RecordIdentifier.dom_id(message),
          renderable: MessageItem.new(message: message),
          layout: false
        )
      end
    end
  end
end
