module Appwork
  module Crm
    module Views
      module Leads
        # Leads to work (open, contacted, qualified) by default; a status pill shows only those
        class Index < Base
          def initialize(leads:, status: nil, q: nil)
            @leads = leads
            @status = status
            @q = q
          end

          def view_template
            crm_header(t("appwork_crm.leads.title"), description: t("appwork_crm.leads.description")) do
              search_form(action: appwork_crm.leads_path, q: @q, placeholder: t("appwork_crm.leads.search"), status: @status)
              Link(href: appwork_crm.new_lead_path, variant: :primary) { t("appwork_crm.leads.new") }
            end

            filter_pills(->(status) { appwork_crm.leads_path(status: status, q: @q.presence) }, current: @status,
                         options: Lead.statuses.keys.map { |s| [ s, status_label(s) ] }, default_label: t("appwork_crm.leads.active"))

            Card(class: "overflow-hidden") do
              Table(id: "leads") do
                TableHeader do
                  TableRow do
                    TableHead { t("appwork_crm.columns.name") }
                    TableHead { t("appwork_crm.columns.company") } if companies?
                    TableHead { t("appwork_crm.columns.email") }
                    TableHead { t("appwork_crm.columns.source") }
                    TableHead { t("appwork_crm.columns.status") }
                    TableHead { t("appwork_crm.columns.owner") }
                  end
                end
                TableBody do
                  empty_row(companies? ? 6 : 5, t("appwork_crm.leads.empty")) if @leads.empty?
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
            end
          end
        end
      end
    end
  end
end
