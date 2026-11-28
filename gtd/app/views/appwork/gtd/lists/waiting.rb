module Appwork
  module Gtd
    module Views
      module Lists
        # What others owe you, the longest waiting first
        class Waiting < Base
          def initialize(actions:, counts: {})
            @actions = actions
            @counts = counts
          end

          def view_template
            gtd_header(t("appwork_gtd.waiting.title"), description: t("appwork_gtd.waiting.description"))
            action_list(@actions, empty: t("appwork_gtd.waiting.empty"))
          end

          private

          def current_tab = :waiting

          def page_title = t("appwork_gtd.waiting.title")
        end
      end
    end
  end
end
