module Appwork
  module Crm
    module Views
      module Companies
        # Companies by name; filtered and sorted by the query string (Lists::Companies)
        class Index < Base
          # list: the Lists::Companies the companies came from
          def initialize(companies:, contact_counts:, list:)
            @companies = companies
            @contact_counts = contact_counts
            @list = list
          end

          def view_template
            crm_header(t("appwork_crm.companies.title"), description: t("appwork_crm.companies.description")) do
              Link(href: appwork_crm.new_company_path, variant: :primary) { t("appwork_crm.companies.new") }
            end

            list_filters

            Card(class: "overflow-hidden") do
              Table(id: "companies") do
                TableHeader do
                  TableRow do
                    sort_head(:name, t("appwork_crm.columns.name"))
                    sort_head(:industry, t("appwork_crm.columns.industry"))
                    TableHead { t("appwork_crm.columns.website") }
                    TableHead(class: "text-right") { t("appwork_crm.columns.contacts") }
                    TableHead { t("appwork_crm.columns.owner") }
                    sort_head(:created, t("appwork_crm.columns.created"))
                  end
                end
                TableBody do
                  empty_list_row(6, t("appwork_crm.companies.empty")) if @companies.empty?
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
              TableCell(class: "whitespace-nowrap text-muted-foreground") { date(company.created_at) }
            end
          end
        end
      end
    end
  end
end
