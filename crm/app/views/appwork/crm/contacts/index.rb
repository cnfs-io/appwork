module Appwork
  module Crm
    module Views
      module Contacts
        class Index < Base
          def initialize(contacts:, q: nil)
            @contacts = contacts
            @q = q
          end

          def view_template
            crm_header(t("appwork_crm.contacts.title"), description: t("appwork_crm.contacts.description")) do
              search_form(action: appwork_crm.contacts_path, q: @q, placeholder: t("appwork_crm.contacts.search"))
              Link(href: appwork_crm.new_contact_path, variant: :primary) { t("appwork_crm.contacts.new") }
            end

            Card(class: "overflow-hidden") do
              Table(id: "contacts") do
                TableHeader do
                  TableRow do
                    TableHead { t("appwork_crm.columns.name") }
                    TableHead { t("appwork_crm.columns.company") } if companies?
                    TableHead { t("appwork_crm.columns.email") }
                    TableHead { t("appwork_crm.columns.phone") }
                    TableHead { t("appwork_crm.columns.owner") }
                  end
                end
                TableBody do
                  empty_row(companies? ? 5 : 4, t("appwork_crm.contacts.empty")) if @contacts.empty?
                  @contacts.each { |contact| row(contact) }
                end
              end
            end
          end

          private

          def section = :contacts

          def page_title = t("appwork_crm.contacts.title")

          def row(contact)
            TableRow(id: dom_id(contact)) do
              TableCell do
                a(href: appwork_crm.contact_path(contact), class: "font-medium hover:underline") { contact.name }
                p(class: "text-xs text-muted-foreground") { contact.title } if contact.title.present?
              end
              if companies?
                TableCell do
                  contact.company ? a(href: appwork_crm.company_path(contact.company), class: "hover:underline") { contact.company.name } : muted
                end
              end
              TableCell { contact.email.presence || muted }
              TableCell { contact.phone.presence || muted }
              TableCell { contact.owner_label || muted }
            end
          end
        end
      end
    end
  end
end
