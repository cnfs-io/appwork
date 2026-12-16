module Appwork
  module Crm
    module Views
      module Leads
        # New and edit: one form (422 with its errors)
        class Form < Base
          def initialize(lead:, owners:)
            @lead = lead
            @owners = owners
          end

          def view_template
            crm_header(page_title)

            Card(class: "max-w-2xl") do
              CardContent(class: "pt-6") do
                form_errors(@lead)
                form_for_action(action: action, method: (@lead.persisted? ? :patch : :post), id: "lead_form", class: "space-y-4") do
                  div(class: "grid gap-4 sm:grid-cols-2") do
                    text_field(@lead, :first_name, required: true)
                    text_field(@lead, :last_name)
                    text_field(@lead, :email, type: :email)
                    text_field(@lead, :phone, type: :tel)
                    text_field(@lead, :title)
                    text_field(@lead, :company_name) if companies?
                    select_field(@lead, :source, Lead::SOURCES.map { |s| [ s, t("appwork_crm.leads.sources.#{s}") ] }, blank: "—")
                    select_field(@lead, :status, statuses)
                  end
                  owner_field(@lead, @owners)
                  text_area(@lead, :notes)
                  host_form_slot(@lead)
                  form_actions(cancel: @lead.persisted? ? appwork_crm.lead_path(@lead) : appwork_crm.leads_path)
                end
              end
            end
          end

          private

          def section = :leads

          def page_title = @lead.persisted? ? t("appwork_crm.leads.edit", name: @lead.name) : t("appwork_crm.leads.new")

          def action = @lead.persisted? ? appwork_crm.lead_path(@lead) : appwork_crm.leads_path

          # Converted is ConvertLead's to set, not the form's (a converted lead keeps it)
          def statuses
            keys = @lead.converted? ? Lead.statuses.keys : Lead.statuses.keys - [ "converted" ]
            keys.map { |s| [ s, status_label(s) ] }
          end
        end
      end
    end
  end
end
