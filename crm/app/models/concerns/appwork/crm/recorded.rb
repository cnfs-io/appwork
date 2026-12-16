module Appwork
  module Crm
    # A lead, contact, company or deal as crm keeps it:
    #
    # - who made it and who last changed it (creator, updater: the request's Current.actor);
    # - each change announced after commit: crm.<record>.created, .updated and .destroyed
    #   (Rails.event, support D8/D9: hosts react with Partitia::Support.on_event). The payload
    #   is id, actor (a GlobalID, or nil from the console) and changed (attribute names, never
    #   values: they may be personal data).
    module Recorded
      extend ActiveSupport::Concern

      UNANNOUNCED = %w[created_at updated_at creator_id creator_type updater_id updater_type].freeze

      included do
        belongs_to :creator, polymorphic: true, optional: true
        belongs_to :updater, polymorphic: true, optional: true

        before_create { self.creator ||= Current.actor }
        before_save(if: :has_changes_to_save?) { self.updater = Current.actor if Current.actor }

        after_create_commit { announce(:created) }
        # Only a change worth announcing: not a touch, nor a save that changed nothing
        after_update_commit(if: -> { announced_changes.any? }) { announce(:updated, changed: announced_changes) }
        after_destroy_commit { announce(:destroyed) }
      end

      def creator_label = Appwork::Crm.owner_label(creator)

      def updater_label = Appwork::Crm.owner_label(updater)

      private

      def announced_changes = saved_changes.keys - UNANNOUNCED

      # crm.<record>.<verb>: "crm.deal.won"
      def announce(verb, **payload)
        Rails.event.notify("crm.#{self.class.name.demodulize.underscore}.#{verb}", id: id, actor: Current.actor&.to_gid_param, **payload)
      end
    end
  end
end
