module Appwork
  module Crm
    module Views
      module Companies
        class Index < Base
          def initialize(companies:, contact_counts:, q: nil)
            @companies = companies
            @contact_counts = contact_counts
            @q = q
          end

          def view_template
            crm_header(t("appwork_crm.companies.title"), description: t("appwork_crm.companies.description")) do
              search_form(action: appwork_crm.companies_path, q: @q, placeholder: t("appwork_crm.companies.search"))
              Link(href: appwork_crm.new_company_path, variant: :primary) { t("appwork_crm.companies.new") }
            end

            Card(class: "overflow-hidden") do
              Table(id: "companies") do
                TableHeader do
                  TableRow do
                    TableHead { t("appwork_crm.columns.name") }
                    TableHead { t("appwork_crm.columns.industry") }
                    TableHead { t("appwork_crm.columns.website") }
                    TableHead(class: "text-right") { t("appwork_crm.columns.contacts") }
                    TableHead { t("appwork_crm.columns.owner") }
                  end
                end
                TableBody do
                  empty_row(5, t("appwork_crm.companies.empty")) if @companies.empty?
                  @companies.each { |company| row(company) }
                end
              end
            end
          end

          private

          def section = :companies

          def page_title = t("appwork_crm.companies.title")

          def row(company)
            TableRow(id: dom_id(company)) do
              TableCell { a(href: appwork_crm.company_path(company), class: "font-medium hover:underline") { company.name } }
              TableCell { company.industry.presence || muted }
              TableCell { company.website.presence || muted }
              TableCell(class: "text-right tabular-nums") { @contact_counts.fetch(company.id, 0).to_s }
              TableCell { company.owner_label || muted }
            end
          end
        end
      end
    end
  end
end
