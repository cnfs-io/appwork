module Appwork
  module Chatter
    # Starts a conversation for a participant: a direct one with another participant (found
    # again if it exists), or a group with a name and members. Others are named by GlobalID
    # (the screens' select and checkboxes); only participants (Appwork::Chatter::Participant)
    # are accepted. Returns the conversation, persisted or with its errors.
    class StartConversation
      def self.call(...) = new(...).call

      def initialize(starter:, kind:, participant_gid: nil, member_gids: [], name: nil)
        @starter = starter
        @kind = kind.to_s
        @participant_gid = participant_gid
        @member_gids = Array(member_gids)
        @name = name
      end

      def call
        @kind == "group" ? start_group : start_direct
      end

      private

      def start_direct
        other = locate(@participant_gid)
        if other.nil? || other == @starter
          return Conversation.new(kind: :direct).tap { |c| c.errors.add(:base, :invalid_participant, message: I18n.t("appwork_chatter.conversations.errors.choose_someone")) }
        end

        Conversation.find_or_create_direct(@starter, other)
      end

      def start_group
        members = [ @starter, *@member_gids.filter_map { |gid| locate(gid) } ].uniq
        conversation = Conversation.new(kind: :group, name: @name.to_s.strip.presence)
        members.each_with_index do |participant, index|
          conversation.memberships.build(participant: participant, role: index.zero? ? :owner : :member)
        end
        conversation.save
        conversation
      end

      def locate(gid)
        record = GlobalID::Locator.locate(gid) if gid.present?
        record if record.is_a?(Participant)
      rescue ActiveRecord::RecordNotFound, URI::Error
        nil
      end
    end
  end
end
