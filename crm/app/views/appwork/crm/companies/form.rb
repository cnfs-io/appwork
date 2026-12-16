module Appwork
  module Crm
    module Views
      module Companies
        class Form < Base
          def initialize(company:, owners:)
            @company = company
            @owners = owners
          end

          def view_template
            crm_header(page_title)

            Card(class: "max-w-2xl") do
              CardContent(class: "pt-6") do
                form_errors(@company)
                form_for_action(action: action, method: (@company.persisted? ? :patch : :post), id: "company_form", class: "space-y-4") do
                  text_field(@company, :name, required: true)
                  div(class: "grid gap-4 sm:grid-cols-2") do
                    text_field(@company, :website)
                    text_field(@company, :phone, type: :tel)
                    text_field(@company, :industry)
                  end
                  owner_field(@company, @owners)
                  text_area(@company, :address, rows: 3)
                  text_area(@company, :notes)
                  host_form_slot(@company)
                  form_actions(cancel: @company.persisted? ? appwork_crm.company_path(@company) : appwork_crm.companies_path)
                end
              end
            end
          end

          private

          def section = :companies

          def page_title = @company.persisted? ? t("appwork_crm.companies.edit", name: @company.name) : t("appwork_crm.companies.new")

          def action = @company.persisted? ? appwork_crm.company_path(@company) : appwork_crm.companies_path
        end
      end
    end
  end
end
