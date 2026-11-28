module Appwork
  module Gtd
    module Views
      module Projects
        class Form < Base
          def initialize(project:, counts: {})
            @project = project
            @counts = counts
          end

          def view_template
            gtd_header(page_title)

            Card(class: "max-w-2xl") do
              CardContent(class: "pt-6") do
                form_errors(@project)
                form_for_action(action: action, method: (@project.persisted? ? :patch : :post), id: "project_form", class: "space-y-4") do
                  text_field(@project, :name, required: true)
                  text_area(@project, :outcome, rows: 3, label: t("appwork_gtd.projects.outcome"))
                  select_field(@project, :status, Project.statuses.keys.map { |s| [ s, t("appwork_gtd.projects.statuses.#{s}") ] })
                  form_actions(cancel: @project.persisted? ? appwork_gtd.project_path(@project) : appwork_gtd.projects_path)
                end
              end
            end
          end

          private

          def current_tab = :projects

          def page_title = @project.persisted? ? t("appwork_gtd.projects.edit", title: @project.name_was) : t("appwork_gtd.projects.new")

          def action = @project.persisted? ? appwork_gtd.project_path(@project) : appwork_gtd.projects_path
        end
      end
    end
  end
end
