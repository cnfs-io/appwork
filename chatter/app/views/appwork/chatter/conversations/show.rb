module Appwork
  module Chatter
    module Views
      module Conversations
        # One conversation: its messages, oldest first, kept scrolled to the newest (a
        # column-reverse box, no JavaScript), new ones appended live over the conversation's
        # Turbo Stream, and the message box
        class Show < Partitia::Ui::View
          include Phlex::Rails::Helpers::TurboStreamFrom

          # earlier_path: the page of messages before these, when there are any
          def initialize(conversation:, title:, messages:, message:, earlier_path: nil)
            @conversation = conversation
            @title = title
            @messages = messages
            @message = message
            @earlier_path = earlier_path
          end

          def view_template
            page_header(@title, description: description) do
              Link(href: appwork_chatter.conversations_path, variant: :ghost) { t("appwork_chatter.conversations.back") }
            end

            # The stream Delivery broadcasts to (the host's Turbo; none, no live updates)
            turbo_stream_from(@conversation) if view_context.respond_to?(:turbo_stream_from)

            Card(class: "flex flex-col overflow-hidden") do
              div(class: "flex h-[28rem] flex-col-reverse overflow-y-auto px-5 py-4") do
                div(id: @conversation.messages_target, class: "space-y-4", data: { chatter: "messages" }) do
                  @messages.each { |message| render MessageItem.new(message: message) }
                end
                p(class: "my-auto text-center text-sm text-muted-foreground") { t("appwork_chatter.conversations.no_messages") } if @messages.empty?
                # Last in a column-reverse box: shown above the messages
                if @earlier_path
                  div(class: "pb-4 text-center") do
                    Link(href: @earlier_path, variant: :link, data: { chatter: "earlier" }) { t("appwork_chatter.conversations.earlier") }
                  end
                end
              end
              div(class: "border-t border-border bg-muted/30 px-5 py-4") do
                render MessageForm.new(conversation: @conversation, message: @message)
              end
            end
          end

          private

          def page_title = @title

          def description
            kind = @conversation.group? ? t("appwork_chatter.conversations.group") : t("appwork_chatter.conversations.direct")
            "#{kind} · #{t('appwork_chatter.conversations.participants', count: @conversation.memberships.size)}"
          end
        end
      end
    end
  end
end
