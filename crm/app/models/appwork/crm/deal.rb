module Appwork
  module Crm
    # An opportunity, moved through the pipeline's stages (Stage) until it reaches a won or
    # lost one; a new deal starts at the first open stage
    class Deal < ApplicationRecord
      include Owned
      include Partitia::Support::Recorded
      include WithActivities
      include WithTasks
      include Searchable

      belongs_to :stage
      belongs_to :contact, optional: true
      belongs_to :company, optional: true
      has_one :lead, dependent: :nullify # the lead it was converted from, if any

      validates :name, presence: true
      validates :amount, numericality: { greater_than_or_equal_to: 0 }
      # An id that names no record is "must exist", not a foreign-key error
      validates :contact, presence: { message: :required }, if: :contact_id?
      validates :company, presence: { message: :required }, if: :company_id?

      before_validation(on: :create) { self.stage ||= Stage.initial }
      before_save :stamp_closed_at, if: :will_save_change_to_stage_id?
      # crm.deal.stage_changed (from_stage_id, to_stage_id), then crm.deal.won or .lost when
      # the stage closes it
      after_update_commit :announce_stage, if: :saved_change_to_stage_id?

      # By the kind of stage the deal is at
      scope :open, -> { where(stage_id: Stage.open.select(:id)) }
      scope :closed, -> { where(stage_id: Stage.closing.select(:id)) }
      scope :won, -> { where(stage_id: Stage.won.select(:id)) }
      scope :lost, -> { where(stage_id: Stage.lost.select(:id)) }
      scope :recent, -> { order(updated_at: :desc) }
      # By its name, its contact's, or (company mode) its company's
      searchable :name do |term|
        by_party = arel_table[:contact_id].in(Contact.search(term).select(:id).arel)
        Appwork::Crm.companies? ? by_party.or(arel_table[:company_id].in(Company.search(term).select(:id).arel)) : by_party
      end

      delegate :open?, :won?, :lost?, to: :stage, allow_nil: true

      # The contact's company when the deal names none
      def account = company || contact&.company

      def to_s = name

      private

      def announce_stage
        from, to = saved_change_to_stage_id
        announce(:stage_changed, from_stage_id: from, to_stage_id: to)
        announce(stage.kind.to_sym, amount: amount.to_s, contact_id: contact_id) if stage&.closing?
      end

      def stamp_closed_at
        self.closed_at = open? ? nil : (closed_at || Time.current)
      end

      # Hosts extend this model here (Partitia::Support.extend_model, support D9): always the
      # last statement
      extension_point
    end
  end
end
