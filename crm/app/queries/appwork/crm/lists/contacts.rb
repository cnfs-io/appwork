module Appwork
  module Crm
    module Lists
      # The contacts list's filters and sort (partitia-ui's list base): by name
      class Contacts < Partitia::Ui::List
        text :q, scope: :search, label: "appwork_crm.filters.search", placeholder: "appwork_crm.contacts.search"
        select :company, column: :company_id, label: "appwork_crm.columns.company", if: -> { Appwork::Crm.companies? },
                         choices: -> { Company.by_name.pluck(:id, :name) }
        owner :owner, label: "appwork_crm.columns.owner"
        date_range :created, column: :created_at, label: "appwork_crm.columns.created"

        sort :name, :last_name, :first_name
        sort :company, if: -> { Appwork::Crm.companies? },
                       using: ->(contacts, dir) { contacts.order(Lists.by_associated(Company, :name, Contact.arel_table[:company_id], dir)) }
        sort :email, :email
        sort :created, :created_at
        default_sort "name"
      end
    end
  end
end
