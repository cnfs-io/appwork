module Appwork
  module Crm
    # Someone who may become a customer: worked from open to qualified (or disqualified), then
    # converted into a contact, and in company mode a company, and optionally a deal
    # (ConvertLead)
    class Lead < ApplicationRecord
      include Owned
      include PersonName
      include WithActivities

      SOURCES = %w[website referral event outbound partner other].freeze

      enum :status, { open: 0, contacted: 1, qualified: 2, disqualified: 3, converted: 4 }, validate: true

      belongs_to :contact, optional: true
      belongs_to :deal, optional: true

      validates :source, inclusion: { in: SOURCES }, allow_blank: true

      scope :active, -> { where(status: %i[open contacted qualified]) }
      scope :recent, -> { order(created_at: :desc) }

      def convertible? = !converted? && !disqualified?
    end
  end
end
