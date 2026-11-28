module Appwork
  module Gtd
    module Views
      module Lists
        # What can be done now, by context; a context pill shows only that one
        class NextActions < Base
          def initialize(groups:, deferred_count:, contexts:, context_id: nil, counts: {})
            @groups = groups
            @deferred_count = deferred_count
            @contexts = contexts
            @context_id = context_id
            @counts = counts
          end

          def view_template
            gtd_header(t("appwork_gtd.next.title"), description: description) do
              Link(href: appwork_gtd.contexts_path, variant: :outline) { t("appwork_gtd.contexts.manage") }
            end

            if @contexts.any?
              filter_pills(current: @context_id, options: [ [ nil, t("appwork_gtd.next.all"), appwork_gtd.next_actions_path ] ] +
                @contexts.map { |c| [ c.id, c.name, appwork_gtd.next_actions_path(context_id: c.id) ] })
            end

            if @groups.empty?
              action_list([], empty: t("appwork_gtd.next.empty"))
            else
              div(class: "space-y-6") do
                @groups.each do |group|
                  section(data: { gtd_context: (group.context&.id || "none").to_s }) do
                    Heading(level: 3, class: "mb-2 text-sm font-semibold uppercase tracking-wide text-muted-foreground") do
                      group.context&.name || t("appwork_gtd.next.no_context")
                    end
                    action_list(group.actions, empty: "", show_context: false)
                  end
                end
              end
            end
          end

          private

          def current_tab = :next

          def page_title = t("appwork_gtd.next.title")

          def description
            text = t("appwork_gtd.next.description")
            @deferred_count.positive? ? "#{text} #{t('appwork_gtd.next.deferred', count: @deferred_count)}" : text
          end
        end
      end
    end
  end
end
