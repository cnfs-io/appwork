module Appwork
  module Crm
    module Views
      module Contacts
        # Contacts by name; filtered and sorted by the query string (Lists::Contacts)
        class Index < Base
          # list: the Lists::Contacts the contacts came from
          def initialize(contacts:, list:)
            @contacts = contacts
            @list = list
          end

          def view_template
            crm_header(t("appwork_crm.contacts.title"), description: t("appwork_crm.contacts.description")) do
              Link(href: appwork_crm.new_contact_path, variant: :primary) { t("appwork_crm.contacts.new") }
            end

            list_filters

            Card(class: "overflow-hidden") do
              Table(id: "contacts") do
                TableHeader do
                  TableRow do
                    sort_head(:name, t("appwork_crm.columns.name"))
                    sort_head(:company, t("appwork_crm.columns.company")) if companies?
                    sort_head(:email, t("appwork_crm.columns.email"))
                    TableHead { t("appwork_crm.columns.phone") }
                    TableHead { t("appwork_crm.columns.owner") }
                    sort_head(:created, t("appwork_crm.columns.created"))
                  end
                end
                TableBody do
                  empty_list_row(companies? ? 6 : 5, t("appwork_crm.contacts.empty")) if @contacts.empty?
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
              TableCell(class: "whitespace-nowrap text-muted-foreground") { date(contact.created_at) }
            end
          end
        end
      end
    end
  end
end
