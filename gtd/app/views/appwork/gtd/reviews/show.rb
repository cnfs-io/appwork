module Appwork
  module Gtd
    module Views
      module Reviews
        # The weekly review: get clear, get current, get creative; then mark it done
        class Show < Base
          def initialize(review:, counts: {})
            @review = review
            @counts = counts
          end

          def view_template
            gtd_header(t("appwork_gtd.review.title"), description: last_reviewed)

            if @review.overdue?
              Alert(variant: :warning, class: "mb-6", id: "review_due") { AlertDescription { t("appwork_gtd.review.due") } }
            end

            div(class: "grid gap-6 lg:grid-cols-2") do
              step(:inbox, @review.inbox.size, appwork_gtd.inbox_path) do
                @review.inbox.empty? ? clear : names(@review.inbox.first(5).map { |a| [ a.title, appwork_gtd.action_path(a) ] })
              end
              step(:stalled, @review.stalled_projects.size, appwork_gtd.projects_path) do
                @review.stalled_projects.empty? ? clear : names(@review.stalled_projects.map { |p| [ p.name, appwork_gtd.project_path(p) ] })
              end
              step(:waiting, @review.stale_waiting.size, appwork_gtd.waiting_path) do
                @review.stale_waiting.empty? ? clear : names(@review.stale_waiting.map { |a| [ "#{a.title} — #{a.waiting_for}", appwork_gtd.action_path(a) ] })
              end
              step(:due, @review.due.size, appwork_gtd.next_actions_path) do
                @review.due.empty? ? clear : names(@review.due.map { |a| [ "#{a.title} · #{I18n.l(a.due_on, format: :short)}", appwork_gtd.action_path(a) ] })
              end
              step(:someday, @review.someday_count, appwork_gtd.someday_path) do
                p(class: "text-sm text-muted-foreground") { t("appwork_gtd.review.steps.someday.hint") }
              end
            end

            Card(class: "mt-6") do
              CardContent(class: "pt-6") do
                form_for_action(action: appwork_gtd.review_path, id: "complete_review", class: "space-y-4") do
                  label(for: "review_notes", class: "text-sm font-medium leading-none") { t("appwork_gtd.review.notes") }
                  Textarea(id: "review_notes", name: "review[notes]", rows: 2)
                  Button(type: :submit) { t("appwork_gtd.review.complete") }
                end
              end
            end
          end

          private

          def current_tab = :review

          def page_title = t("appwork_gtd.review.title")

          def last_reviewed
            last = @review.last_review
            last ? t("appwork_gtd.review.last", date: date(last.completed_at)) : t("appwork_gtd.review.never")
          end

          def step(key, count, href, &)
            Card(data: { gtd_review: key.to_s }) do
              CardHeader(class: "flex-row items-center justify-between space-y-0") do
                CardTitle(class: "text-base") { t("appwork_gtd.review.steps.#{key}.title") }
                a(href: href, class: "text-sm tabular-nums text-muted-foreground hover:underline") { count.to_s }
              end
              CardContent(&)
            end
          end

          def clear = p(class: "text-sm text-muted-foreground") { t("appwork_gtd.review.clear") }

          def names(items)
            ul(class: "space-y-1 text-sm") do
              items.each { |label, href| li { a(href: href, class: "hover:underline") { label } } }
            end
          end
        end
      end
    end
  end
end
