module Appwork
  module Chatter
    # One message: who sent it, when, and what it says. The conversation screen lists these,
    # and Delivery broadcasts one to the conversation's stream, so a message looks the same
    # whether it was there on load or arrived live (its id lets Turbo replace a duplicate).
    class MessageItem < Partitia::Ui::Component
      def initialize(message:)
        @message = message
      end

      def view_template
        div(id: dom_id(@message), class: "flex gap-3", data: { chatter: "message" }) do
          render Initials.new(sender_name, size: :sm)
          div(class: "min-w-0 flex-1") do
            div(class: "flex items-baseline gap-2") do
              span(class: "text-sm font-medium") { sender_name }
              time(datetime: @message.created_at&.iso8601, class: "text-xs text-muted-foreground") { timestamp }
            end
            p(class: "mt-0.5 whitespace-pre-line break-words text-sm leading-6 text-foreground", data: { chatter: "content" }) { @message.content }
          end
        end
      end

      private

      def sender_name = self.class.sender_name(@message)

      # The sender's name, or "Former participant" once they are deleted
      def self.sender_name(message)
        message.sender&.chatter_display_name || I18n.t("appwork_chatter.messages.former_participant")
      end

      def timestamp
        return "" unless @message.created_at

        format = @message.created_at.to_date == Time.zone.today ? :today : :earlier
        I18n.l(@message.created_at, format: t("appwork_chatter.messages.time.#{format}"))
      end
    end
  end
end
