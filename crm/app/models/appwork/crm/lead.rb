module Appwork
  module Crm
    # Someone who may become a customer: worked from open to qualified (or disqualified), then
    # converted into a contact, and in company mode a company, and optionally a deal
    # (ConvertLead)
    class Lead < ApplicationRecord
      include Owned
      include Partitia::Support::Recorded
      include PersonName
      include WithActivities
      include WithTasks
      include Searchable

      enum :status, { open: 0, contacted: 1, qualified: 2, disqualified: 3, converted: 4 }, validate: true

      belongs_to :contact, optional: true
      belongs_to :deal, optional: true

      validates :source, inclusion: { in: ->(_) { sources } }, allow_blank: true

      searchable :first_name, :last_name, :email, :phone, :company_name

      # crm.lead.converted (contact_id, deal_id), when ConvertLead converts it
      after_update_commit -> { announce(:converted, contact_id: contact_id, deal_id: deal_id) },
                          if: -> { saved_change_to_status?(to: "converted") }

      scope :active, -> { where(status: %i[open contacted qualified]) }
      scope :recent, -> { order(created_at: :desc) }

      # Where a lead may come from (Appwork::Crm::Config sources)
      def self.sources = Array(Appwork::Crm.config.sources).map(&:to_s)

      # [source, label] pairs, for a select
      def self.source_options = sources.map { |source| [ source, source_label(source) ] }

      def self.source_label(source) = I18n.t("appwork_crm.leads.sources.#{source}", default: source.to_s.humanize)

      def convertible? = !converted? && !disqualified?

      # Hosts extend this model here (Partitia::Support.extend_model, support D9): always the
      # last statement
      extension_point
    end
  end
end
