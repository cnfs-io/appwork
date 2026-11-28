module Appwork
  module Crm
    # An opportunity, moved through the pipeline's stages (Stage) until it reaches a won or
    # lost one; a new deal starts at the first open stage
    class Deal < ApplicationRecord
      include Owned
      include WithActivities

      belongs_to :stage
      belongs_to :contact, optional: true
      belongs_to :company, optional: true
      has_one :lead, dependent: :nullify # the lead it was converted from, if any

      validates :name, presence: true
      validates :amount, numericality: { greater_than_or_equal_to: 0 }

      before_validation(on: :create) { self.stage ||= Stage.initial }
      before_save :stamp_closed_at, if: :will_save_change_to_stage_id?

      # By the kind of stage the deal is at
      scope :open, -> { where(stage_id: Stage.open.select(:id)) }
      scope :closed, -> { where(stage_id: Stage.closing.select(:id)) }
      scope :won, -> { where(stage_id: Stage.won.select(:id)) }
      scope :lost, -> { where(stage_id: Stage.lost.select(:id)) }
      scope :recent, -> { order(updated_at: :desc) }

      delegate :open?, :won?, :lost?, to: :stage, allow_nil: true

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
