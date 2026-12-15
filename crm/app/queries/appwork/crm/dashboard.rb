module Appwork
  module Crm
    # The figures on crm's home screen: leads to work, the open pipeline by stage, what was
    # won this month, the latest activity, and how many of the user's tasks are overdue
    class Dashboard
      StageTotal = Data.define(:stage, :count, :amount)

      # user: whose tasks count (the signed-in user), or nil
      def initialize(now: Time.current, user: nil)
        @now = now
        @user = user
      end

      def active_leads = Lead.active.count

      def open_deals = Deal.open.count

      def pipeline_amount = Deal.open.sum(:amount)

      def overdue_tasks = @user ? MyTasks.new(assignee: @user, today: @now.to_date).overdue_count : 0

      def won_this_month = Deal.won.where(closed_at: @now.all_month).sum(:amount)

      # Every open stage (a Stage), in position order, with its count and value (zero when empty)
      def pipeline
        counts = Deal.open.group(:stage_id).count
        amounts = Deal.open.group(:stage_id).sum(:amount)
        Stage.open.ordered.map { |stage| StageTotal.new(stage: stage, count: counts[stage.id] || 0, amount: amounts[stage.id] || 0) }
      end

      # Where "won this month" links: the first won stage's deals
      def won_stage = Stage.won.ordered.first

      def recent_activities(limit: 10) = Activity.recent.includes(:subject, :author).limit(limit).to_a
    end
  end
end
