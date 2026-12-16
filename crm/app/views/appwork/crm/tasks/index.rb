module Appwork
  module Crm
    module Views
      module Tasks
        # "My tasks": the signed-in user's open tasks by when they are due (overdue first), or
        # (the Done pill) the ones they finished most recently; the quick add above
        class Index < Base
          # groups: MyTasks#groups (the open view), done: MyTasks#done (the done view)
          def initialize(owners:, subjects:, groups: nil, done: nil)
            @groups = groups
            @done = done
            @owners = owners
            @subjects = subjects
          end

          def view_template
            crm_header(t("appwork_crm.tasks.title"), description: t("appwork_crm.tasks.description"))

            filter_pills(current: (@done ? "done" : nil),
                         options: [ [ nil, t("appwork_crm.tasks.open"), appwork_crm.tasks_path(view: nil) ],
                                    [ "done", t("appwork_crm.tasks.done"), appwork_crm.tasks_path(view: "done") ] ])

            div(class: "max-w-3xl space-y-6") do
              Card { CardContent(class: "pt-6") { render TaskForm.new(owners: @owners, subjects: @subjects, return_to: return_to) } }
              @done ? done_list : open_groups
            end
          end

          private

          def section = :tasks

          def page_title = t("appwork_crm.tasks.title")

          def return_to = appwork_crm.tasks_path(view: (@done ? "done" : nil))

          def open_groups
            if @groups.values.all?(&:empty?)
              p(id: "tasks_empty", class: "text-sm text-muted-foreground") { t("appwork_crm.tasks.empty") }
              return
            end

            @groups.each do |group, tasks|
              next if tasks.empty?

              task_group("tasks_#{group}", t("appwork_crm.tasks.groups.#{group}"), tasks, alert: group == :overdue)
            end
          end

          def done_list
            if @done.empty?
              p(id: "tasks_empty", class: "text-sm text-muted-foreground") { t("appwork_crm.tasks.none_done") }
            else
              task_group("tasks_done", t("appwork_crm.tasks.done"), @done)
            end
          end

          def task_group(id, title, tasks, alert: false)
            Card(id: id) do
              CardHeader(class: "flex-row items-baseline justify-between space-y-0 pb-2") do
                CardTitle(class: [ "text-base", (alert ? "text-destructive" : nil) ]) { title }
                span(class: "text-sm tabular-nums text-muted-foreground") { tasks.size.to_s }
              end
              CardContent do
                ul(class: "divide-y divide-border") do
                  tasks.each { |task| render TaskItem.new(task: task, return_to: return_to, show_assignee: false) }
                end
              end
            end
          end
        end
      end
    end
  end
end
