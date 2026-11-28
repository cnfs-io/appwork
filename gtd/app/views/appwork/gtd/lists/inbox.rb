module Appwork
  module Gtd
    module Views
      module Lists
        # Capture what has your attention; clarify each item, newest first, until it is empty
        class Inbox < Base
          def initialize(actions:, counts: {})
            @actions = actions
            @counts = counts
          end

          def view_template
            gtd_header(t("appwork_gtd.inbox.title"), description: t("appwork_gtd.inbox.description"))

            Card(class: "mb-6 p-4") { render CaptureForm.new }

            action_list(@actions, empty: t("appwork_gtd.inbox.empty"))
          end

          private

          def current_tab = :inbox

          def page_title = t("appwork_gtd.inbox.title")
        end
      end
    end
  end
end
