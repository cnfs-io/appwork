module Appwork
  module Chatter
    class ConversationsController < ApplicationController
      partitia_rate_limit :appwork_chatter_conversation, only: :create
      before_action -> { find_conversation(params[:id]) }, only: :show

      def index
        render Views::Conversations::Index.new(
          entries: Inbox.new(current_participant).entries,
          candidates: participant_candidates
        )
      end

      def show
        render conversation_view(Message.new)
      end

      def create
        conversation = StartConversation.call(
          starter: current_participant, kind: params[:kind],
          participant_gid: params[:participant_gid], member_gids: params[:member_gids], name: params[:name]
        )

        if conversation.persisted?
          redirect_to conversation, status: :see_other
        else
          alert = conversation.errors.full_messages.to_sentence.presence || t("appwork_chatter.conversations.errors.not_started")
          redirect_to conversations_path, alert: alert, status: :see_other
        end
      end
    end
  end
end
