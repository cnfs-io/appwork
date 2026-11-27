module Appwork
  module Crm
    # The figures on crm's home screen: leads to work, the open pipeline by stage, what was
    # won this month, and the latest activity
    class Dashboard
      StageTotal = Data.define(:stage, :count, :amount)

      def initialize(now: Time.current)
        @now = now
      end

      def active_leads = Lead.active.count

      def open_deals = Deal.open.count

      def pipeline_amount = Deal.open.sum(:amount)

      def won_this_month = Deal.won.where(closed_at: @now.all_month).sum(:amount)

      # Every open stage, in order, with its count and value (zero when empty)
      def pipeline
        counts = Deal.open.group(:stage).count
        amounts = Deal.open.group(:stage).sum(:amount)
        Deal::OPEN_STAGES.map { |stage| StageTotal.new(stage: stage, count: counts[stage] || 0, amount: amounts[stage] || 0) }
      end

      def recent_activities(limit: 10) = Activity.recent.includes(:subject, :author).limit(limit).to_a
    end
  end
end
