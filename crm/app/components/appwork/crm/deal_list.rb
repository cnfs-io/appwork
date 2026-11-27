module Appwork
  module Crm
    # A contact's or company's deals, newest first, with a link to add one for it
    class DealList < Partitia::Ui::Component
      include Phlex::Rails::Helpers::NumberToCurrency

      def initialize(deals:, new_deal_path:)
        @deals = deals
        @new_deal_path = new_deal_path
      end

      def view_template
        Card(id: "deals") do
          CardHeader(class: "flex-row items-center justify-between space-y-0") do
            CardTitle(class: "text-base") { t("appwork_crm.deals.title") }
            Link(href: @new_deal_path, variant: :ghost, size: :sm) { t("appwork_crm.add") }
          end
          CardContent do
            if @deals.empty?
              p(class: "text-sm text-muted-foreground") { t("appwork_crm.deals.empty") }
            else
              ul(class: "space-y-3 text-sm") do
                @deals.each do |deal|
                  li(id: dom_id(deal), class: "flex items-center justify-between gap-2") do
                    a(href: appwork_crm.deal_path(deal), class: "truncate font-medium hover:underline") { deal.name }
                    span(class: "shrink-0 tabular-nums text-muted-foreground") { "#{t("appwork_crm.deals.stages.#{deal.stage}")} · #{money(deal.amount)}" }
                  end
                end
              end
            end
          end
        end
      end

      private

      def money(amount)
        currency = Appwork::Crm.config.currency
        number_to_currency(amount, unit: currency == "USD" ? "$" : "#{currency} ", precision: 0)
      end
    end
  end
end
