module Appwork
  module Gtd
    # One action in a list: a button that completes it (or reopens it, when done), its title,
    # and what matters about it (context, project, due, start, who it waits for)
    class ActionItem < Partitia::Ui::Component
      def initialize(action:, show_context: true, show_project: true)
        @action = action
        @show_context = show_context
        @show_project = show_project
      end

      def view_template
        li(id: dom_id(@action), class: "flex items-start gap-3 px-5 py-3") do
          toggle unless @action.inbox?
          div(class: "min-w-0 flex-1") do
            a(href: appwork_gtd.action_path(@action),
              class: [ "font-medium hover:underline", (@action.done? ? "text-muted-foreground line-through" : nil) ]) { @action.title }
            meta = meta_items
            div(class: "mt-1 flex flex-wrap items-center gap-2 text-xs text-muted-foreground") { meta.each { |item| item.call } } if meta.any?
          end
          if @action.inbox?
            Link(href: appwork_gtd.action_path(@action), variant: :outline, size: :sm) { t("appwork_gtd.inbox.clarify") }
          end
        end
      end

      private

      def toggle
        done = @action.done?
        path = done ? appwork_gtd.reopen_action_path(@action) : appwork_gtd.complete_action_path(@action)
        form_for_action(action: path, method: :patch, class: "pt-0.5") do
          button(type: "submit", aria_label: t(done ? "appwork_gtd.actions.reopen" : "appwork_gtd.actions.complete"), data: { gtd: "toggle" },
                 class: [ "flex size-5 items-center justify-center rounded-full border transition-colors",
                          done ? "border-primary bg-primary text-primary-foreground" : "border-border hover:border-primary" ]) do
            plain "✓" if done
          end
        end
      end

      def meta_items
        items = []
        items << -> { Badge(variant: :outline, size: :sm) { @action.context.name } } if @show_context && @action.context
        items << -> { a(href: appwork_gtd.project_path(@action.project), class: "hover:underline") { @action.project.name } } if @show_project && @action.project
        items << -> { span(class: (@action.overdue? ? "font-medium text-destructive" : nil)) { t("appwork_gtd.actions.due", date: short(@action.due_on)) } } if @action.due_on
        items << -> { span { t("appwork_gtd.actions.starts", date: short(@action.start_on)) } } if @action.deferred?
        items << -> { span { t("appwork_gtd.actions.waiting_on", who: @action.waiting_for) } } if @action.waiting? && @action.waiting_for.present?
        items
      end

      def short(date) = I18n.l(date, format: :short)
    end
  end
end
