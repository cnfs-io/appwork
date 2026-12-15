module Appwork
  module Crm
    # The pipeline board: every stage in position order with its deals, their count and summed
    # amount. An open stage holds all its deals (soonest expected close first); a won or lost
    # one only those closed in the last CLOSED_WINDOW (latest first), its totals covering just
    # those, and `older` counting the rest. The same totals are the "pipeline by stage" report.
    class DealBoard
      CLOSED_WINDOW = 30.days

      Column = Data.define(:stage, :deals, :count, :amount, :older) do
        # Only recently closed deals (a won or lost stage)
        def windowed? = stage.closing?
      end

      # owner: only that owner's deals (Mine), or nil for everyone's
      def initialize(owner: nil, now: Time.current)
        @owner = owner
        @now = now
      end

      def self.window_days = CLOSED_WINDOW.in_days.to_i

      def columns
        deals = shown.includes(:owner, :company, contact: :company).to_a
        by_stage = deals.group_by(&:stage_id)
        closed = scope.closed.group(:stage_id).count
        Stage.ordered.map do |stage|
          list = sort(stage, by_stage.fetch(stage.id, []))
          Column.new(stage: stage, deals: list, count: list.size, amount: list.sum { |deal| deal.amount || 0 },
                     older: stage.closing? ? closed.fetch(stage.id, 0) - list.size : 0)
        end
      end

      # The ids of the shown deals with an overdue open task (a Set)
      def overdue_task_deal_ids
        @overdue_task_deal_ids ||= Task.overdue(@now.to_date).where(subject_type: Deal.polymorphic_name, subject_id: shown.select(:id))
                                       .distinct.pluck(:subject_id).to_set
      end

      private

      def scope = @owner ? Deal.where(owner: @owner) : Deal.all

      # Every open deal, and those closed within the window
      def shown = scope.open.or(scope.closed.where(closed_at: (@now - CLOSED_WINDOW)..))

      def sort(stage, deals)
        return deals.sort_by { |deal| [ -deal.closed_at.to_i, deal.name ] } if stage.closing?

        deals.sort_by { |deal| [ deal.expected_close_on ? 0 : 1, deal.expected_close_on || Date.new, deal.name ] }
      end
    end
  end
end
