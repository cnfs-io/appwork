module Appwork
  module Crm
    # One person's tasks, as "My tasks" shows them: the open ones by when they are due (overdue,
    # today, upcoming, no date), soonest first, and the latest done
    class MyTasks
      GROUPS = %i[overdue today upcoming undated].freeze

      def initialize(assignee:, today: Date.current)
        @assignee = assignee
        @today = today
      end

      # { overdue: [Task], today: [...], upcoming: [...], undated: [...] }
      def groups
        tasks = scope.open.by_due.includes(:subject, :assignee).to_a
        grouped = tasks.group_by { |task| group_of(task) }
        GROUPS.index_with { |group| grouped.fetch(group, []) }
      end

      def done(limit: 50) = scope.recently_completed.includes(:subject, :assignee).limit(limit).to_a

      def overdue_count = scope.overdue(@today).count

      private

      def scope = Task.assigned_to(@assignee)

      def group_of(task)
        return :undated if task.due_on.nil?
        return :overdue if task.due_on < @today

        task.due_on == @today ? :today : :upcoming
      end
    end
  end
end
