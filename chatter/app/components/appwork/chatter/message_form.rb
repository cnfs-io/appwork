module Appwork
  module Chatter
    # The message box under a conversation: a plain form (works with or without Turbo), its
    # error beside the field after a failed send (422)
    class MessageForm < Partitia::Ui::Component
      def initialize(conversation:, message:)
        @conversation = conversation
        @message = message
      end

      def view_template
        errors = @message.errors[:content]
        form_for_action(action: appwork_chatter.conversation_messages_path(@conversation), id: "new_message", class: "space-y-2") do
          div(class: "flex items-center gap-2") do
            label(for: "message_content", class: "sr-only") { t("appwork_chatter.messages.form.label") }
            Input(type: :text, id: "message_content", name: "message[content]", value: (@message.content if errors.any?),
                  placeholder: t("appwork_chatter.messages.form.placeholder"), autocomplete: "off", autofocus: true,
                  aria_invalid: (errors.any? ? "true" : nil), class: [ "flex-1", (errors.any? ? "border-destructive" : nil) ])
            Button(type: :submit, data: { chatter: "send" }) { t("appwork_chatter.messages.form.submit") }
          end
          p(class: "text-sm text-destructive", id: "message_content_error") { errors.to_sentence.upcase_first } if errors.any?
        end
      end
    end
  end
end
