module Appwork
  module Chatter
    class MessagesController < ApplicationController
      partitia_rate_limit :appwork_chatter_message, only: :create
      before_action -> { find_conversation(params[:conversation_id]) }

      # A plain form post: 303 back to the conversation (Turbo Drive follows it, without Turbo
      # the browser does); the new message reaches every open copy of the conversation over
      # its Turbo Stream (Delivery). A blank message answers 422 with the form's error.
      def create
        message = @conversation.messages.build(content: params.expect(message: [ :content ])[:content], sender: current_participant)

        if message.save
          redirect_to conversation_path(@conversation), status: :see_other
        else
          render conversation_view(message), status: :unprocessable_content
        end
      end
    end
  end
end
