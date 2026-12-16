module Appwork
  module Chatter
    class Conversation < ApplicationRecord
      # scopes: false avoids generating a `group` class scope, which would clash
      # with ActiveRecord's `group` query method. The `direct?`/`group?` predicates
      # and `kind:` assignment still work.
      enum :kind, { direct: 0, group: 1 }, scopes: false

      has_many :memberships, dependent: :destroy
      has_many :messages, dependent: :destroy

      validates :name, presence: true, if: :group?
      validate :direct_has_exactly_two_members, if: :direct?

      # Find an existing direct conversation between the two participants, or create
      # one. This is the DM entry point; blocking/privacy rules would later hook here.
      def self.find_or_create_direct(participant_a, participant_b)
        existing = direct_between(participant_a, participant_b)
        return existing if existing

        conversation = new(kind: :direct)
        conversation.memberships.build(participant: participant_a)
        conversation.memberships.build(participant: participant_b)
        conversation.save!
        conversation
      end

      # Returns the direct conversation whose two memberships are exactly this pair,
      # or nil. Works across heterogeneous participant types.
      def self.direct_between(participant_a, participant_b)
        a_ids = Membership.where(participant: participant_a).select(:conversation_id)
        b_ids = Membership.where(participant: participant_b).select(:conversation_id)

        where(kind: :direct)
          .where(id: a_ids)
          .where(id: b_ids)
          .find { |conversation| conversation.memberships.size == 2 }
      end

      # The Turbo Stream target new messages are appended to (the show screen's list)
      def self.messages_target(id) = "conversation_#{id}_messages"

      def messages_target = self.class.messages_target(id)

      def participants
        memberships.map(&:participant)
      end

      def member?(participant)
        return false if participant.nil?

        memberships.any? do |membership|
          membership.participant_type == participant.class.polymorphic_name && membership.participant_id == participant.id
        end
      end

      # For a DM, the participant on the other side of the conversation from viewer.
      def other_participant(viewer)
        participants.find { |p| p != viewer }
      end

      # A human label for the conversation from a given viewer's perspective.
      def display_title(viewer)
        return name if group?

        other = other_participant(viewer)
        other ? other.chatter_display_name : I18n.t("appwork_chatter.conversations.direct")
      end

      private

      def direct_has_exactly_two_members
        return if memberships.size == 2

        errors.add(:base, "a direct conversation must have exactly two participants")
      end

      # Hosts extend this model here (Partitia::Support.extend_model, support D9): always the
      # last statement
      extension_point
    end
  end
end
