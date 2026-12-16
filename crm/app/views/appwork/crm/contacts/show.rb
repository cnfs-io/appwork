module Appwork
  module Crm
    module Views
      module Contacts
        class Show < Base
          def initialize(contact:, deals:, activities:, tasks:, owners:)
            @contact = contact
            @deals = deals
            @activities = activities
            @tasks = tasks
            @owners = owners
          end

          def view_template
            crm_header(@contact.name, description: description) do
              Link(href: appwork_crm.edit_contact_path(@contact), variant: :outline) { t("appwork_crm.edit") }
              delete_button(appwork_crm.contact_path(@contact), confirm: t("appwork_crm.confirm_delete", name: @contact.name))
            end

            div(class: "grid gap-6 lg:grid-cols-3") do
              div(class: "space-y-6 lg:col-span-2") do
                details(rows, record: @contact)
                render ActivityFeed.new(subject: @contact, activities: @activities)
                record_history(@contact)
              end
              div(class: "space-y-6") do
                render TaskCard.new(subject: @contact, tasks: @tasks, owners: @owners)
                render DealList.new(deals: @deals, new_deal_path: appwork_crm.new_deal_path(contact_id: @contact.id, company_id: @contact.company_id))
              end
            end
          end

          private

          def section = :contacts

          def page_title = @contact.name

          def description = [ @contact.title, (@contact.company&.name if companies?) ].compact_blank.join(" · ").presence

          def rows
            rows = {}
            if companies?
              rows[t("appwork_crm.columns.company")] = @contact.company && -> { a(href: appwork_crm.company_path(@contact.company), class: "hover:underline") { @contact.company.name } }
            end
            rows.merge(
              t("appwork_crm.columns.email") => @contact.email && -> { a(href: "mailto:#{@contact.email}", class: "hover:underline") { @contact.email } },
              t("appwork_crm.columns.phone") => @contact.phone,
              t("appwork_crm.columns.title") => @contact.title,
              t("appwork_crm.columns.owner") => @contact.owner_label,
              t("appwork_crm.columns.from_lead") => @contact.lead && -> { a(href: appwork_crm.lead_path(@contact.lead), class: "hover:underline") { date(@contact.lead.converted_at) } },
              t("appwork_crm.columns.notes") => @contact.notes
            )
          end
        end
      end
    end
  end
end
