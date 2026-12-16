module Appwork
  module Chatter
    # Starts a conversation for a participant: a direct one with another participant (found
    # again if it exists), or a group with a name and members. Others are named by GlobalID
    # (the screens' select and checkboxes); only participants (Appwork::Chatter::Participant)
    # among `candidates` are accepted, so a forged GlobalID adds no one the starter may not
    # pick. Returns the conversation, persisted or with its errors.
    #
    # candidates: whom the starter may add; default the host's
    # Appwork::Chatter.participant_candidates
    class StartConversation
      def self.call(...) = new(...).call

      def initialize(starter:, kind:, participant_gid: nil, member_gids: [], name: nil, candidates: nil)
        @starter = starter
        @kind = kind.to_s
        @participant_gid = participant_gid
        @member_gids = Array(member_gids)
        @name = name
        @candidates = candidates && Array(candidates)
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

      # The participant a GlobalID names, if the starter may add them; nil for anything else
      # (no such record, a class that isn't a Participant or doesn't exist, garbage)
      def locate(gid)
        return if gid.blank?

        record = GlobalID::Locator.locate(gid.to_s, only: Participant)
        record if record.is_a?(Participant) && candidates.include?(record)
      rescue ActiveRecord::RecordNotFound, URI::Error, NameError
        nil
      end

      def candidates = @candidates ||= Array(Appwork::Chatter.participant_candidates.call)
    end
  end
end
