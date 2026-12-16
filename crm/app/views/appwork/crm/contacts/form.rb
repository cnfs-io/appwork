module Appwork
  module Crm
    module Views
      module Contacts
        class Form < Base
          def initialize(contact:, owners:, companies: [])
            @contact = contact
            @owners = owners
            @companies = companies
          end

          def view_template
            crm_header(page_title)

            Card(class: "max-w-2xl") do
              CardContent(class: "pt-6") do
                form_errors(@contact)
                form_for_action(action: action, method: (@contact.persisted? ? :patch : :post), id: "contact_form", class: "space-y-4") do
                  div(class: "grid gap-4 sm:grid-cols-2") do
                    text_field(@contact, :first_name, required: true)
                    text_field(@contact, :last_name)
                    text_field(@contact, :email, type: :email)
                    text_field(@contact, :phone, type: :tel)
                    text_field(@contact, :title)
                    select_field(@contact, :company_id, @companies.map { |c| [ c.id, c.name ] }, blank: "—", label: t("appwork_crm.columns.company")) if companies?
                  end
                  owner_field(@contact, @owners)
                  text_area(@contact, :notes)
                  host_form_slot(@contact)
                  form_actions(cancel: @contact.persisted? ? appwork_crm.contact_path(@contact) : appwork_crm.contacts_path)
                end
              end
            end
          end

          private

          def section = :contacts

          def page_title = @contact.persisted? ? t("appwork_crm.contacts.edit", name: @contact.name) : t("appwork_crm.contacts.new")

          def action = @contact.persisted? ? appwork_crm.contact_path(@contact) : appwork_crm.contacts_path
        end
      end
    end
  end
end
