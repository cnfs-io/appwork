module Appwork
  module Gtd
    module Views
      module Projects
        # A project: its outcome, its actions by status, and adding the next one
        class Show < Base
          GROUPS = %w[next waiting someday inbox done].freeze

          def initialize(project:, actions:, contexts:, counts: {})
            @project = project
            @actions = actions
            @contexts = contexts
            @counts = counts
          end

          def view_template
            gtd_header(@project.name, description: @project.outcome) do
              project_badge(@project.status)
              Link(href: appwork_gtd.edit_project_path(@project), variant: :outline) { t("appwork_gtd.edit") }
              delete_button(appwork_gtd.project_path(@project), confirm: t("appwork_gtd.projects.confirm_delete", title: @project.name))
            end

            if @project.stalled?
              Alert(variant: :warning, class: "mb-6", id: "stalled") do
                AlertTitle { t("appwork_gtd.projects.stalled") }
                AlertDescription { t("appwork_gtd.projects.stalled_hint") }
              end
            end

            Card(class: "mb-6 p-4") { render CaptureForm.new(project: @project) }

            by_status = @actions.group_by(&:status)
            div(class: "space-y-6") do
              GROUPS.each do |status|
                next unless by_status[status]

                section(data: { gtd_status: status }) do
                  Heading(level: 3, class: "mb-2 text-sm font-semibold uppercase tracking-wide text-muted-foreground") { t("appwork_gtd.actions.statuses.#{status}") }
                  action_list(by_status[status], empty: "", show_project: false)
                end
              end
              action_list([], empty: t("appwork_gtd.projects.no_actions")) if @actions.empty?
            end
          end

          private

          def current_tab = :projects

          def page_title = @project.name
        end
      end
    end
  end
end
