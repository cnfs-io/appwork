module Appwork
  module Gtd
    # The inbox's box: type what has your attention, press Enter, think about it later
    class CaptureForm < Partitia::Ui::Component
      def initialize(project: nil)
        @project = project
      end

      def view_template
        form_for_action(action: appwork_gtd.actions_path, id: (@project ? "new_project_action" : "capture"), class: "flex items-center gap-2") do
          if @project
            input(type: "hidden", name: "gtd_action[project_id]", value: @project.id, autocomplete: "off")
            input(type: "hidden", name: "gtd_action[status]", value: "next", autocomplete: "off")
          end
          label(for: field_id, class: "sr-only") { placeholder }
          Input(type: :text, id: field_id, name: "gtd_action[title]", required: true, autocomplete: "off", placeholder: placeholder,
                autofocus: @project.nil?, class: "flex-1")
          Button(type: :submit) { t(@project ? "appwork_gtd.projects.add_action" : "appwork_gtd.inbox.capture") }
        end
      end

      private

      def field_id = @project ? "project_action_title" : "capture_title"

      def placeholder = t(@project ? "appwork_gtd.projects.action_placeholder" : "appwork_gtd.inbox.placeholder")
    end
  end
end
