module Appwork
  module Gtd
    module Views
      module Actions
        class Form < Base
          def initialize(action:, contexts:, projects:, counts: {})
            @action = action
            @contexts = contexts
            @projects = projects
            @counts = counts
          end

          def view_template
            gtd_header(t("appwork_gtd.actions.edit", title: @action.title_was.presence || @action.title))

            Card(class: "max-w-2xl") do
              CardContent(class: "pt-6") do
                form_errors(@action)
                form_for_action(action: appwork_gtd.action_path(@action), method: :patch, id: "action_form", class: "space-y-4") do
                  text_field(@action, :title, required: true)
                  div(class: "grid gap-4 sm:grid-cols-2") do
                    select_field(@action, :status, Action.statuses.keys.map { |s| [ s, t("appwork_gtd.actions.statuses.#{s}") ] })
                    select_field(@action, :context_id, context_choices(@contexts), blank: "—", label: Action.human_attribute_name(:context))
                    select_field(@action, :project_id, project_choices(projects), blank: "—", label: Action.human_attribute_name(:project))
                    text_field(@action, :waiting_for)
                    text_field(@action, :start_on, type: :date)
                    text_field(@action, :due_on, type: :date)
                  end
                  text_area(@action, :notes)
                  form_actions(cancel: appwork_gtd.action_path(@action))
                end
              end
            end
          end

          private

          def page_title = @action.title

          # The active projects, and the action's own even when it is not active
          def projects = @action.project && !@projects.include?(@action.project) ? [ *@projects, @action.project ] : @projects
        end
      end
    end
  end
end
