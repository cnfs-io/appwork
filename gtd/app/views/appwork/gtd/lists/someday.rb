module Appwork
  module Gtd
    module Views
      module Lists
        # Maybe later: actions and projects parked until a review brings them back
        class Someday < Base
          def initialize(actions:, projects:, counts: {})
            @actions = actions
            @projects = projects
            @counts = counts
          end

          def view_template
            gtd_header(t("appwork_gtd.someday.title"), description: t("appwork_gtd.someday.description"))

            div(class: "grid gap-6 lg:grid-cols-3") do
              div(class: "lg:col-span-2") { action_list(@actions, empty: t("appwork_gtd.someday.empty")) }
              Card do
                CardHeader { CardTitle(class: "text-base") { t("appwork_gtd.projects.title") } }
                CardContent do
                  if @projects.empty?
                    p(class: "text-sm text-muted-foreground") { t("appwork_gtd.someday.no_projects") }
                  else
                    ul(class: "space-y-2 text-sm") do
                      @projects.each { |project| li { a(href: appwork_gtd.project_path(project), class: "font-medium hover:underline") { project.name } } }
                    end
                  end
                end
              end
            end
          end

          private

          def current_tab = :someday

          def page_title = t("appwork_gtd.someday.title")
        end
      end
    end
  end
end
