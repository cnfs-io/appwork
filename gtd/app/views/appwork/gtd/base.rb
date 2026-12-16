module Appwork
  module Gtd
    module Views
      # gtd's screens: partitia-ui's View (its form fields and view helpers), gtd's list tabs
      # above the page header, and the action list and choices gtd's screens share
      class Base < Partitia::Ui::View
        PROJECT_BADGES = { "active" => :success, "someday" => :sky, "done" => :primary, "dropped" => :gray }.freeze

        private

        # Which tab is current (:inbox, :next, :waiting, :someday, :projects, :review, :done)
        def current_tab = nil

        # The shared helpers' words (form.save, delete, filter...) are gtd's
        def i18n_scope = "appwork_gtd"

        # { inbox: n }: the count beside the Inbox tab
        def counts = @counts || {}

        def gtd_header(title, description: nil, &actions)
          render SectionNav.new(current: current_tab, inbox_count: counts[:inbox])
          page_header(title, description: description, &actions)
        end

        def project_badge(status) = Badge(variant: PROJECT_BADGES.fetch(status.to_s, :outline), size: :sm) { t("appwork_gtd.projects.statuses.#{status}") }

        # A list of actions in a card, or what to say when there are none
        def action_list(actions, empty:, **opts)
          Card(class: "overflow-hidden") do
            if actions.empty?
              p(class: "px-5 py-10 text-center text-sm text-muted-foreground") { empty }
            else
              ul(class: "divide-y divide-border", data: { gtd: "actions" }) do
                actions.each { |action| render ActionItem.new(action: action, **opts) }
              end
            end
          end
        end

        # params[:action] is Rails' own (the controller action), so an Action posts as gtd_action
        def param_key(record) = record.is_a?(Action) ? ActionsController::PARAM_KEY.to_s : record.model_name.param_key

        def context_choices(contexts) = contexts.map { |c| [ c.id, c.name ] }

        def project_choices(projects) = projects.map { |p| [ p.id, p.name ] }
      end
    end
  end
end
