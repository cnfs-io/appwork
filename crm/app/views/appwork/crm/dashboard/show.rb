module Appwork
  module Crm
    module Views
      module Dashboard
        # crm's home: the figures that matter, the open pipeline by stage, the latest activity
        class Show < Base
          def initialize(dashboard:)
            @dashboard = dashboard
          end

          def view_template
            crm_header(t("appwork_crm.dashboard.title"), description: t("appwork_crm.dashboard.description")) do
              Link(href: appwork_crm.new_lead_path, variant: :outline) { t("appwork_crm.leads.new") }
              Link(href: appwork_crm.new_deal_path, variant: :primary) { t("appwork_crm.deals.new") }
            end

            overdue = @dashboard.overdue_tasks
            # No hover prefetch (Turbo's): each tile and stage is a list's worth of queries
            div(class: "mb-6 grid gap-4 sm:grid-cols-2 lg:grid-cols-5", data: { turbo_prefetch: "false" }) do
              stat(:overdue_tasks, overdue, appwork_crm.tasks_path, alert: overdue.positive?)
              stat(:active_leads, @dashboard.active_leads, appwork_crm.leads_path)
              stat(:open_deals, @dashboard.open_deals, appwork_crm.deals_path)
              stat(:pipeline, money(@dashboard.pipeline_amount), appwork_crm.board_deals_path)
              stat(:won_this_month, money(@dashboard.won_this_month), appwork_crm.deals_path(stage: @dashboard.won_stage&.id))
            end

            div(class: "grid gap-6 lg:grid-cols-2", data: { turbo_prefetch: "false" }) do
              pipeline
              recent_activity
            end
          end

          private

          def section = :dashboard

          def page_title = t("appwork_crm.dashboard.title")

          def stat(key, value, href, alert: false)
            a(href: href, class: "block", data: { crm_stat: key.to_s }) do
              Card(class: "p-5 transition-colors hover:bg-muted/50") do
                p(class: "text-sm text-muted-foreground") { t("appwork_crm.dashboard.stats.#{key}") }
                p(class: [ "mt-1 text-2xl font-semibold tabular-nums", (alert ? "text-destructive" : nil) ]) { value.to_s }
              end
            end
          end

          def pipeline
            stages = @dashboard.pipeline
            top = stages.map(&:amount).max.to_f
            Card do
              CardHeader(class: "flex-row items-center justify-between space-y-0") do
                CardTitle(class: "text-base") { t("appwork_crm.dashboard.pipeline") }
                Link(href: appwork_crm.board_deals_path, variant: :ghost, size: :sm, data: { crm: "board" }) { t("appwork_crm.dashboard.board") }
              end
              CardContent(class: "space-y-4") do
                stages.each do |total|
                  a(href: appwork_crm.deals_path(stage: total.stage.id), class: "block space-y-1", data: { crm_stage: total.stage.id.to_s }) do
                    div(class: "flex items-baseline justify-between text-sm") do
                      span(class: "font-medium") { total.stage.name }
                      span(class: "tabular-nums text-muted-foreground") { "#{t('appwork_crm.deals.count', count: total.count)} · #{money(total.amount)}" }
                    end
                    div(class: "h-2 rounded-full bg-muted") do
                      width = top.zero? ? 0 : (total.amount.to_f / top * 100).round
                      div(class: "h-2 rounded-full bg-primary", style: "width: #{width}%")
                    end
                  end
                end
              end
            end
          end

          def recent_activity
            activities = @dashboard.recent_activities
            Card do
              CardHeader { CardTitle(class: "text-base") { t("appwork_crm.dashboard.recent") } }
              CardContent do
                if activities.empty?
                  p(class: "text-sm text-muted-foreground") { t("appwork_crm.activities.empty") }
                else
                  ul(class: "divide-y divide-border") do
                    activities.each do |activity|
                      li(class: "py-3 text-sm") do
                        div(class: "flex items-baseline justify-between gap-2") do
                          a(href: url_for_subject(activity.subject), class: "font-medium hover:underline") { activity.subject.to_s }
                          span(class: "shrink-0 text-xs text-muted-foreground") { I18n.l(activity.occurred_at, format: :short) }
                        end
                        p(class: "truncate text-muted-foreground") { "#{t("appwork_crm.activities.kinds.#{activity.kind}")}: #{activity.body}" }
                      end
                    end
                  end
                end
              end
            end
          end

          def url_for_subject(subject) = appwork_crm.polymorphic_path(subject)
        end
      end
    end
  end
end
