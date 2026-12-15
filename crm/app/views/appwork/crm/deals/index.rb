module Appwork
  module Crm
    module Views
      module Deals
        # Open deals by default, most recently changed first; filtered (a stage by its id, won,
        # lost, all), sorted and paged by the query string (Lists::Deals)
        class Index < Base
          # deals: the list's page; list: the Lists::Deals they came from; total: the summed
          # amount of every deal the list matches
          def initialize(deals:, list:, total:)
            @deals = deals
            @list = list
            @total = total
          end

          def view_template
            crm_header(t("appwork_crm.deals.title"), description: t("appwork_crm.deals.description")) do
              view_switch(:list)
              Link(href: appwork_crm.new_deal_path, variant: :primary) { t("appwork_crm.deals.new") }
            end

            # The total is in the frame: it changes with the filters
            list_table("deals", note: t("appwork_crm.deals.total", total: money(@total))) do |table|
              TableHeader do
                TableRow do
                  table.sort_head(:name, t("appwork_crm.columns.deal"))
                  TableHead { companies? ? t("appwork_crm.columns.company") : t("appwork_crm.columns.contact") }
                  table.sort_head(:stage, t("appwork_crm.columns.stage"))
                  table.sort_head(:amount, t("appwork_crm.columns.amount"), class: "text-right")
                  table.sort_head(:close, t("appwork_crm.columns.close"))
                  TableHead { t("appwork_crm.columns.owner") }
                end
              end
              TableBody do
                empty_list_row(6, t("appwork_crm.deals.empty")) if @deals.empty?
                @deals.each { |deal| row(deal) }
              end
            end
          end

          private

          def section = :deals

          def page_title = t("appwork_crm.deals.title")

          def row(deal)
            TableRow(id: dom_id(deal)) do
              TableCell { a(href: appwork_crm.deal_path(deal), class: "font-medium hover:underline") { deal.name } }
              TableCell { party(deal) }
              TableCell { stage_badge(deal.stage) }
              TableCell(class: "text-right tabular-nums") { money(deal.amount) }
              TableCell { deal.closed_at ? date(deal.closed_at) : (date(deal.expected_close_on) || muted) }
              TableCell { deal.owner_label || muted }
            end
          end

          # Whom the deal is with: its company (company mode), else its contact
          def party(deal)
            record = (deal.account if companies?) || deal.contact
            return muted unless record

            a(href: appwork_crm.polymorphic_path(record), class: "hover:underline") { record.to_s }
          end
        end
      end
    end
  end
end
