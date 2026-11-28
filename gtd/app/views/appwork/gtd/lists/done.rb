module Appwork
  module Gtd
    module Views
      module Lists
        # The latest hundred done, newest first (each can be reopened)
        class Done < Base
          def initialize(actions:, counts: {})
            @actions = actions
            @counts = counts
          end

          def view_template
            gtd_header(t("appwork_gtd.done.title"), description: t("appwork_gtd.done.description"))
            action_list(@actions, empty: t("appwork_gtd.done.empty"))
          end

          private

          def current_tab = :done

          def page_title = t("appwork_gtd.done.title")
        end
      end
    end
  end
end
