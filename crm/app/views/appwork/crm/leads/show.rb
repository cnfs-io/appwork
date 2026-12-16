module Appwork
  module Crm
    module Views
      module Leads
        # A lead: who they are, where they came from, its activity, and converting it
        class Show < Base
          def initialize(lead:, activities:, tasks:, owners:)
            @lead = lead
            @activities = activities
            @tasks = tasks
            @owners = owners
          end

          def view_template
            crm_header(@lead.name, description: description) do
              Link(href: appwork_crm.edit_lead_path(@lead), variant: :outline) { t("appwork_crm.edit") }
              delete_button(appwork_crm.lead_path(@lead), confirm: t("appwork_crm.confirm_delete", name: @lead.name))
            end

            div(class: "grid gap-6 lg:grid-cols-3") do
              div(class: "space-y-6 lg:col-span-2") do
                details(rows, record: @lead)
                render ActivityFeed.new(subject: @lead, activities: @activities)
                record_history(@lead)
              end
              div(class: "space-y-6") do
                render TaskCard.new(subject: @lead, tasks: @tasks, owners: @owners)
                @lead.converted? ? converted_card : convert_card
              end
            end
          end

          private

          def section = :leads

          def page_title = @lead.name

          def description = [ @lead.title, (@lead.company_name if companies?) ].compact_blank.join(" · ").presence

          def rows
            rows = {
              t("appwork_crm.columns.status") => -> { status_badge(@lead.status) },
              t("appwork_crm.columns.email") => @lead.email,
              t("appwork_crm.columns.phone") => @lead.phone,
              t("appwork_crm.columns.source") => (@lead.source.present? ? t("appwork_crm.leads.sources.#{@lead.source}") : nil),
              t("appwork_crm.columns.owner") => @lead.owner_label,
              t("appwork_crm.columns.created") => date(@lead.created_at)
            }
            rows[t("appwork_crm.columns.company")] = @lead.company_name if companies?
            rows[t("appwork_crm.columns.notes")] = @lead.notes
            rows
          end

          def convert_card
            Card(id: "convert") do
              CardHeader do
                CardTitle(class: "text-base") { t("appwork_crm.leads.convert.title") }
                CardDescription { t(companies? ? "appwork_crm.leads.convert.description_company" : "appwork_crm.leads.convert.description") }
              end
              CardContent do
                if @lead.convertible?
                  form_for_action(action: appwork_crm.convert_lead_path(@lead), id: "convert_lead", class: "space-y-4") do
                    div(class: "space-y-2") do
                      label(for: "deal_name", class: "text-sm font-medium leading-none") { t("appwork_crm.leads.convert.deal_name") }
                      Input(type: :text, id: "deal_name", name: "deal[name]", autocomplete: "off",
                            placeholder: t("appwork_crm.leads.convert.deal_placeholder"))
                    end
                    div(class: "space-y-2") do
                      label(for: "deal_amount", class: "text-sm font-medium leading-none") { t("appwork_crm.leads.convert.deal_amount") }
                      Input(type: :number, id: "deal_amount", name: "deal[amount]", min: 0, step: "0.01", autocomplete: "off")
                    end
                    Button(type: :submit, class: "w-full") { t("appwork_crm.leads.convert.submit") }
                  end
                else
                  p(class: "text-sm text-muted-foreground") { t("appwork_crm.leads.convert.not_convertible") }
                end
              end
            end
          end

          def converted_card
            Card(id: "converted") do
              CardHeader do
                CardTitle(class: "text-base") { t("appwork_crm.leads.converted.title") }
                CardDescription { t("appwork_crm.leads.converted.description", date: date(@lead.converted_at)) }
              end
              CardContent(class: "space-y-2 text-sm") do
                p { a(href: appwork_crm.contact_path(@lead.contact), class: "font-medium hover:underline") { @lead.contact.name } } if @lead.contact
                p { a(href: appwork_crm.deal_path(@lead.deal), class: "font-medium hover:underline") { @lead.deal.name } } if @lead.deal
              end
            end
          end
        end
      end
    end
  end
end
