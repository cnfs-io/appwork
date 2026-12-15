module Appwork
  module Crm
    # A record's open tasks, soonest first, and the quick add for one about it
    class TaskCard < Partitia::Ui::Component
      def initialize(subject:, tasks:, owners:)
        @subject = subject
        @tasks = tasks
        @owners = owners
      end

      def view_template
        Card(id: "tasks") do
          CardHeader(class: "flex-row items-center justify-between space-y-0") do
            CardTitle(class: "text-base") { t("appwork_crm.tasks.card_title") }
            Link(href: appwork_crm.tasks_path, variant: :ghost, size: :sm) { t("appwork_crm.tasks.mine") }
          end
          CardContent(class: "space-y-4") do
            if @tasks.empty?
              p(class: "text-sm text-muted-foreground") { t("appwork_crm.tasks.none_open") }
            else
              ul(class: "divide-y divide-border", data: { crm: "tasks" }) do
                @tasks.each { |task| render TaskItem.new(task: task, return_to: return_to, show_subject: false) }
              end
            end
            render TaskForm.new(owners: @owners, return_to: return_to, subject: @subject)
          end
        end
      end

      private

      def return_to = appwork_crm.polymorphic_path(@subject)
    end
  end
end
