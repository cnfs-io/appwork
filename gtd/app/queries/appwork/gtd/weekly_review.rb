module Appwork
  module Gtd
    # What the weekly review walks through for one owner: get clear (the inbox), get current
    # (stalled projects, stale waiting-fors, what is due), get creative (someday/maybe)
    class WeeklyReview
      def initialize(owner, today: Date.current, config: Appwork::Gtd.config)
        @owner = owner
        @today = today
        @config = config
      end

      def inbox = actions.in_status(:inbox).recent.to_a

      def stalled_projects = Project.owned_by(@owner).stalled.ordered.to_a

      def stale_waiting
        actions.in_status(:waiting).where(waiting_since: ..(@today - @config.waiting_stale_days).end_of_day).order(:waiting_since).to_a
      end

      # Open actions due within the coming week, overdue ones included
      def due = actions.due_by(@today + 7).includes(:project).by_due.to_a

      def someday_count = actions.in_status(:someday).count + Project.owned_by(@owner).someday.count

      def last_review = Review.owned_by(@owner).latest_first.first

      def overdue?
        last = last_review
        last.nil? || last.completed_at.to_date <= @today - @config.review_interval_days
      end

      private

      def actions = Action.owned_by(@owner)
    end
  end
end
