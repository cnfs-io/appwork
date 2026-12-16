module Appwork
  module Crm
    module Views
      module Search
        # The search box's results: leads, contacts, companies (company mode) and deals that
        # match, a card per kind with the first few and a link to the whole list filtered the
        # same way (Search)
        class Show < Base
          # groups: Search#groups
          def initialize(q:, groups:)
            @q = q
            @groups = groups
          end

          def view_template
            crm_header(t("appwork_crm.search.title"), description: t("appwork_crm.search.description"))

            if @q.empty?
              p(id: "search_prompt", class: "text-sm text-muted-foreground") { t("appwork_crm.search.prompt") }
            elsif @groups.sum(&:total).zero?
              p(id: "search_none", class: "text-sm text-muted-foreground") { t("appwork_crm.search.none", q: @q) }
            else
              div(class: "grid gap-6 md:grid-cols-2") { @groups.each { |group| group_card(group) if group.total.positive? } }
            end
          end

          private

          def page_title = t("appwork_crm.search.title")

          def search_term = @q

          def group_card(group)
            Card(id: "search_#{group.key}") do
              CardHeader(class: "flex-row items-center justify-between space-y-0") do
                CardTitle(class: "text-base") { "#{t("appwork_crm.sections.#{group.key}")} (#{group.total})" }
                if group.total > group.records.size
                  Link(href: list_path(group.key), variant: :ghost, size: :sm) { t("appwork_crm.search.see_all", count: group.total) }
                end
              end
              CardContent do
                ul(class: "space-y-2 text-sm") { group.records.each { |record| result(record) } }
              end
            end
          end

          def result(record)
            li(id: dom_id(record), class: "flex items-center justify-between gap-2") do
              a(href: appwork_crm.polymorphic_path(record), class: "truncate font-medium hover:underline") { record.to_s }
              span(class: "shrink-0 truncate text-muted-foreground") { detail(record) }
            end
          end

          def detail(record)
            case record
            when Lead then [ (record.company_name if companies?), status_label(record.status) ].compact_blank.join(" · ")
            when Contact then [ (record.company&.name if companies?), record.email ].compact_blank.join(" · ")
            when Company then record.industry.to_s
            when Deal then "#{record.stage.name} · #{money(record.amount)}"
            end
          end

          # The kind's list with the same text filter, every status or stage
          def list_path(key)
            case key
            when :leads then appwork_crm.leads_path(q: @q, status: Lists::Leads::ALL)
            when :contacts then appwork_crm.contacts_path(q: @q)
            when :companies then appwork_crm.companies_path(q: @q)
            when :deals then appwork_crm.deals_path(q: @q, stage: Lists::Deals::ALL)
            end
          end
        end
      end
    end
  end
end
