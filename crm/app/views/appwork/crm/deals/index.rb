module Appwork
  module Crm
    module Views
      module Deals
        # Open deals by default; a stage pill (by stage id) shows only that stage, closing ones included
        class Index < Base
          def initialize(deals:, stages:, stage: nil)
            @deals = deals
            @stages = stages
            @stage = stage
          end

          def view_template
            crm_header(t("appwork_crm.deals.title"), description: t("appwork_crm.deals.description", total: money(@deals.sum(&:amount)))) do
              view_switch(:list)
              Link(href: appwork_crm.new_deal_path, variant: :primary) { t("appwork_crm.deals.new") }
            end

            filter_pills(->(id) { appwork_crm.deals_path(stage: id) }, current: @stage&.id,
                         options: @stages.map { |s| [ s.id, s.name ] }, default_label: t("appwork_crm.deals.open"))

            Card(class: "overflow-hidden") do
              Table(id: "deals") do
                TableHeader do
                  TableRow do
                    TableHead { t("appwork_crm.columns.deal") }
                    TableHead { companies? ? t("appwork_crm.columns.company") : t("appwork_crm.columns.contact") }
                    TableHead { t("appwork_crm.columns.stage") }
                    TableHead(class: "text-right") { t("appwork_crm.columns.amount") }
                    TableHead { t("appwork_crm.columns.close") }
                    TableHead { t("appwork_crm.columns.owner") }
                  end
                end
                TableBody do
                  empty_row(6, t("appwork_crm.deals.empty")) if @deals.empty?
                  @deals.each { |deal| row(deal) }
                end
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
