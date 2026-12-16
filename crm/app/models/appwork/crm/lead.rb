module Appwork
  module Crm
    # Someone who may become a customer: worked from open to qualified (or disqualified), then
    # converted into a contact, and in company mode a company, and optionally a deal
    # (ConvertLead)
    class Lead < ApplicationRecord
      include Owned
      include Recorded
      include PersonName
      include WithActivities
      include WithTasks
      include Searchable

      SOURCES = %w[website referral event outbound partner other].freeze

      enum :status, { open: 0, contacted: 1, qualified: 2, disqualified: 3, converted: 4 }, validate: true

      belongs_to :contact, optional: true
      belongs_to :deal, optional: true

      validates :source, inclusion: { in: SOURCES }, allow_blank: true

      searchable :first_name, :last_name, :email, :phone, :company_name

      # crm.lead.converted (contact_id, deal_id), when ConvertLead converts it
      after_update_commit -> { announce(:converted, contact_id: contact_id, deal_id: deal_id) },
                          if: -> { saved_change_to_status?(to: "converted") }

      scope :active, -> { where(status: %i[open contacted qualified]) }
      scope :recent, -> { order(created_at: :desc) }

      def convertible? = !converted? && !disqualified?

      # Hosts extend this model here (Partitia::Support.extend_model, support D9): always the
      # last statement
      extension_point
    end
  end
end
