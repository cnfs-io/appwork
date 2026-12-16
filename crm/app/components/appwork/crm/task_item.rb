module Appwork
  module Crm
    # One task as a row: a round button that marks it done (or, done, reopens it), its title,
    # when it is due (red when overdue), what it is about and whom it is for; Start for a task
    # not begun, and delete (each a plain form to TasksController, back to return_to). My tasks
    # leaves out whom it is for (you); a record's card, what it is about.
    class TaskItem < Partitia::Ui::Component
      def initialize(task:, return_to:, show_subject: true, show_assignee: true, today: Date.current)
        @task = task
        @return_to = return_to
        @show_subject = show_subject
        @show_assignee = show_assignee
        @today = today
      end

      def view_template
        li(id: dom_id(@task), class: "flex items-start gap-3 py-2", data: { crm_task_status: @task.status }) do
          toggle
          div(class: "min-w-0 flex-1") do
            p(class: [ "break-words text-sm font-medium", (@task.done? ? "text-muted-foreground line-through" : nil) ]) { @task.title }
            meta
          end
          div(class: "flex shrink-0 items-center gap-1") do
            status_form(:in_progress, t("appwork_crm.tasks.start"), variant: :ghost) if @task.todo?
            delete_form
          end
        end
      end

      private

      def toggle
        to, label = @task.done? ? [ :todo, t("appwork_crm.tasks.reopen") ] : [ :done, t("appwork_crm.tasks.mark_done") ]
        form_for_action(action: appwork_crm.task_path(@task), method: :patch, class: "pt-0.5") do
          hidden_fields(to)
          button(type: "submit", aria_label: "#{label}: #{@task.title}", title: label, data: { crm_task_toggle: to.to_s },
                 class: [ "flex h-5 w-5 items-center justify-center rounded-full border text-xs transition-colors",
                          @task.done? ? "border-primary bg-primary text-primary-foreground" : "border-input hover:border-primary hover:bg-accent" ]) do
            plain(@task.done? ? "✓" : "")
          end
        end
      end

      def meta
        parts = []
        parts << -> { due } if @task.due_on || @task.done?
        parts << -> { badge_in_progress } if @task.in_progress?
        parts << -> { subject_link } if @show_subject && @task.subject
        parts << -> { plain @task.assignee_label } if @show_assignee && @task.assignee
        return if parts.empty?

        p(class: "mt-0.5 flex flex-wrap items-center gap-x-1.5 text-xs text-muted-foreground") do
          parts.each_with_index do |part, i|
            span(aria_hidden: "true") { "·" } if i.positive?
            span { part.call }
          end
        end
      end

      def due
        if @task.done?
          plain t("appwork_crm.tasks.done_on", on: short(@task.completed_at.to_date)) if @task.completed_at
        elsif @task.overdue?(@today)
          span(class: "font-medium text-destructive") { t("appwork_crm.tasks.due_on", on: short(@task.due_on)) }
        else
          plain t("appwork_crm.tasks.due_on", on: short(@task.due_on))
        end
      end

      def badge_in_progress = Badge(variant: :sky, size: :sm) { t("appwork_crm.tasks.statuses.in_progress") }

      def subject_link
        a(href: appwork_crm.polymorphic_path(@task.subject), class: "hover:underline hover:text-foreground") { @task.subject.to_s }
      end

      def status_form(to, label, variant:)
        form_for_action(action: appwork_crm.task_path(@task), method: :patch) do
          hidden_fields(to)
          Button(type: :submit, variant: variant, size: :sm, data: { crm_task_status_to: to.to_s }) { label }
        end
      end

      def delete_form
        form_for_action(action: appwork_crm.task_path(@task), method: :delete) do
          input(type: "hidden", name: "return_to", value: @return_to, autocomplete: "off")
          button(type: "submit", class: "px-1 text-xs text-muted-foreground hover:text-destructive", aria_label: "#{t('appwork_crm.delete')}: #{@task.title}") { "×" }
        end
      end

      def hidden_fields(status)
        input(type: "hidden", name: "task[status]", value: status.to_s, autocomplete: "off")
        input(type: "hidden", name: "return_to", value: @return_to, autocomplete: "off")
      end

      def short(date) = I18n.l(date, format: :short)
    end
  end
end
