module Appwork
  module Crm
    module Views
      module Deals
        class Form < Base
          def initialize(deal:, owners:, stages:, contacts:, companies: [])
            @deal = deal
            @owners = owners
            @stages = stages
            @contacts = contacts
            @companies = companies
          end

          def view_template
            crm_header(page_title)

            Card(class: "max-w-2xl") do
              CardContent(class: "pt-6") do
                form_errors(@deal)
                form_for_action(action: action, method: (@deal.persisted? ? :patch : :post), id: "deal_form", class: "space-y-4") do
                  text_field(@deal, :name, required: true)
                  div(class: "grid gap-4 sm:grid-cols-2") do
                    text_field(@deal, :amount, type: :number, step: "0.01")
                    select_field(@deal, :stage_id, @stages.map { |s| [ s.id, s.name ] }, label: t("appwork_crm.columns.stage"))
                    select_field(@deal, :contact_id, @contacts.map { |c| [ c.id, c.name ] }, blank: "—", label: t("appwork_crm.columns.contact"))
                    select_field(@deal, :company_id, @companies.map { |c| [ c.id, c.name ] }, blank: "—", label: t("appwork_crm.columns.company")) if companies?
                    text_field(@deal, :expected_close_on, type: :date, label: t("appwork_crm.columns.expected_close"))
                  end
                  owner_field(@deal, @owners)
                  text_area(@deal, :notes)
                  host_form_slot(@deal)
                  form_actions(cancel: @deal.persisted? ? appwork_crm.deal_path(@deal) : appwork_crm.deals_path)
                end
              end
            end
          end

          private

          def section = :deals

          def page_title = @deal.persisted? ? t("appwork_crm.deals.edit", name: @deal.name) : t("appwork_crm.deals.new")

          def action = @deal.persisted? ? appwork_crm.deal_path(@deal) : appwork_crm.deals_path
        end
      end
    end
  end
end
