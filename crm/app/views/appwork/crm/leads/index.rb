module Appwork
  module Crm
    module Views
      module Leads
        # Leads to work (open, contacted, qualified) by default, newest first; filtered and
        # sorted by the query string (Lists::Leads)
        class Index < Base
          # list: the Lists::Leads the leads came from
          def initialize(leads:, list:)
            @leads = leads
            @list = list
          end

          def view_template
            crm_header(t("appwork_crm.leads.title"), description: t("appwork_crm.leads.description")) do
              Link(href: appwork_crm.new_lead_path, variant: :primary) { t("appwork_crm.leads.new") }
            end

            list_filters

            Card(class: "overflow-hidden") do
              Table(id: "leads") do
                TableHeader do
                  TableRow do
                    sort_head(:name, t("appwork_crm.columns.name"))
                    sort_head(:company, t("appwork_crm.columns.company")) if companies?
                    sort_head(:email, t("appwork_crm.columns.email"))
                    sort_head(:source, t("appwork_crm.columns.source"))
                    sort_head(:status, t("appwork_crm.columns.status"))
                    TableHead { t("appwork_crm.columns.owner") }
                    sort_head(:created, t("appwork_crm.columns.created"))
                  end
                end
                TableBody do
                  empty_list_row(companies? ? 7 : 6, t("appwork_crm.leads.empty")) if @leads.empty?
                  @leads.each { |lead| row(lead) }
                end
              end
            end
          end

          private

          def section = :leads

          def page_title = t("appwork_crm.leads.title")

          def row(lead)
            TableRow(id: dom_id(lead)) do
              TableCell { a(href: appwork_crm.lead_path(lead), class: "font-medium hover:underline") { lead.name } }
              TableCell { lead.company_name.presence || muted } if companies?
              TableCell { lead.email.presence || muted }
              TableCell { lead.source.present? ? t("appwork_crm.leads.sources.#{lead.source}") : muted }
              TableCell { status_badge(lead.status) }
              TableCell { lead.owner_label || muted }
              TableCell(class: "whitespace-nowrap text-muted-foreground") { date(lead.created_at) }
            end
          end
        end
      end
    end
  end
end
