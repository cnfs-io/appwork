module Appwork
  module Crm
    # A step in the pipeline deals move through, in position order. Its kind says what being
    # there means: open (still being worked), won or lost (closing: the deal's closed_at is
    # stamped). The pipeline always keeps an open stage and a won stage; a stage a deal is at
    # cannot be deleted.
    class Stage < ApplicationRecord
      DEFAULTS = [ [ "Qualification", :open ], [ "Proposal", :open ], [ "Negotiation", :open ], [ "Won", :won ], [ "Lost", :lost ] ].freeze
      REQUIRED_KINDS = %w[open won].freeze

      enum :kind, { open: 0, won: 1, lost: 2 }, validate: true

      # Checked before the association's restriction, so the refusal says why
      before_destroy :check_destroyable
      has_many :deals, dependent: :restrict_with_error

      validates :name, presence: true, uniqueness: { case_sensitive: false }
      validates :position, numericality: { only_integer: true }
      validate :keeps_required_kinds, on: :update, if: :will_save_change_to_kind?

      before_validation(on: :create) { self.position ||= (self.class.maximum(:position) || 0) + 1 }

      scope :ordered, -> { order(:position, :id) }
      scope :closing, -> { where(kind: %i[won lost]) }

      class << self
        # Where a new deal starts: the first open stage
        def initial = open.ordered.first

        # The default pipeline (DEFAULTS), only when there is none yet. Returns the stages it
        # made (none on a second run).
        def seed_defaults!
          return [] if exists?

          transaction do
            DEFAULTS.each_with_index.map { |(name, kind), i| create!(name: name, kind: kind, position: i + 1) }
          end
        end
      end

      def closing? = !open?

      # Swaps the stage with its neighbour (:up or :down) and numbers the pipeline 1..n
      def move!(direction)
        ids = self.class.ordered.ids
        from = ids.index(id)
        to = direction.to_s == "up" ? from - 1 : from + 1
        return false if to.negative? || to >= ids.size

        ids[from], ids[to] = ids[to], ids[from]
        transaction { ids.each.with_index(1) { |stage_id, position| self.class.where(id: stage_id).update_all(position: position) } }
        reload
        true
      end

      def to_s = name

      private

      # The only stage of a kind the pipeline needs (open, won)
      def last_of_required_kind?(kind)
        REQUIRED_KINDS.include?(kind) && !self.class.where(kind: kind).where.not(id: id).exists?
      end

      def keeps_required_kinds
        was = kind_in_database
        errors.add(:kind, I18n.t("appwork_crm.stages.errors.last_kind", kind: kind_label(was))) if last_of_required_kind?(was)
      end

      def check_destroyable
        if deals.exists?
          errors.add(:base, I18n.t("appwork_crm.stages.errors.in_use", name: name, count: deals.count))
        elsif last_of_required_kind?(kind)
          errors.add(:base, I18n.t("appwork_crm.stages.errors.last_stage", name: name, kind: kind_label(kind)))
        end
        throw :abort if errors.any?
      end

      def kind_label(kind) = I18n.t("appwork_crm.stages.kinds.#{kind}").downcase
    end
  end
end
