module Appwork
  module Chatter
    # A participant's conversations, most recently active first, each with what the list
    # shows: its title from the participant's side, kind, member count and last message.
    class Inbox
      Entry = Data.define(:conversation, :title, :group, :members, :last_message)

      def initialize(participant)
        @participant = participant
      end

      def entries
        @entries ||= begin
          conversations = @participant.conversations.includes(memberships: :participant).order(updated_at: :desc).to_a
          last = last_messages(conversations.map(&:id))
          conversations.map do |conversation|
            Entry.new(conversation: conversation, title: conversation.display_title(@participant),
                      group: conversation.group?, members: conversation.memberships.size,
                      last_message: last[conversation.id])
          end
        end
      end

      private

      # conversation id => its newest message (one query for the ids, one for the messages)
      def last_messages(conversation_ids)
        return {} if conversation_ids.empty?

        ids = Message.unscoped.where(conversation_id: conversation_ids).group(:conversation_id).maximum(:id).values
        Message.unscoped.where(id: ids).includes(:sender).index_by(&:conversation_id)
      end
    end
  end
end
