module Appwork
  module Gtd
    module Views
      module Projects
        # Projects by status (active by default); an active one with no next action is stalled
        class Index < Base
          def initialize(projects:, next_counts:, status:, counts: {})
            @projects = projects
            @next_counts = next_counts
            @status = status
            @counts = counts
          end

          def view_template
            gtd_header(t("appwork_gtd.projects.title"), description: t("appwork_gtd.projects.description")) do
              Link(href: appwork_gtd.new_project_path, variant: :primary) { t("appwork_gtd.projects.new") }
            end

            filter_pills(current: @status, options: Project.statuses.keys.map { |s| [ s, t("appwork_gtd.projects.statuses.#{s}"), appwork_gtd.projects_path(status: s) ] })

            Card(class: "overflow-hidden") do
              if @projects.empty?
                p(class: "px-5 py-10 text-center text-sm text-muted-foreground") { t("appwork_gtd.projects.empty") }
              else
                ul(class: "divide-y divide-border", id: "projects") { @projects.each { |project| row(project) } }
              end
            end
          end

          private

          def current_tab = :projects

          def page_title = t("appwork_gtd.projects.title")

          def row(project)
            next_count = @next_counts.fetch(project.id, 0)
            li(id: dom_id(project), class: "flex items-center gap-4 px-5 py-3") do
              div(class: "min-w-0 flex-1") do
                a(href: appwork_gtd.project_path(project), class: "font-medium hover:underline") { project.name }
                p(class: "truncate text-sm text-muted-foreground") { project.outcome } if project.outcome.present?
              end
              if project.active? && next_count.zero?
                Badge(variant: :warning, size: :sm, data: { gtd: "stalled" }) { t("appwork_gtd.projects.stalled") }
              elsif project.active?
                span(class: "text-sm tabular-nums text-muted-foreground") { t("appwork_gtd.projects.next_count", count: next_count) }
              else
                project_badge(project.status)
              end
            end
          end
        end
      end
    end
  end
end
