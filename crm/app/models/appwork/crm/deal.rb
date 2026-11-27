module Appwork
  module Crm
    # An opportunity, moved through a fixed set of stages until it is won or lost
    class Deal < ApplicationRecord
      include Owned
      include WithActivities

      OPEN_STAGES = %w[qualification proposal negotiation].freeze
      CLOSED_STAGES = %w[won lost].freeze

      enum :stage, { qualification: 0, proposal: 1, negotiation: 2, won: 3, lost: 4 }, validate: true

      belongs_to :contact, optional: true
      belongs_to :company, optional: true
      has_one :lead, dependent: :nullify # the lead it was converted from, if any

      validates :name, presence: true
      validates :amount, numericality: { greater_than_or_equal_to: 0 }

      before_save :stamp_closed_at, if: :will_save_change_to_stage?

      scope :open, -> { where(stage: OPEN_STAGES) }
      scope :closed, -> { where(stage: CLOSED_STAGES) }
      scope :recent, -> { order(updated_at: :desc) }

      def open? = OPEN_STAGES.include?(stage)

      # The contact's company when the deal names none
      def account = company || contact&.company

      def to_s = name

      private

      def stamp_closed_at
        self.closed_at = open? ? nil : (closed_at || Time.current)
      end
    end
  end
end
