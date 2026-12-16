module Appwork
  module Crm
    module Lists
      # The leads list's filters and sort (partitia-ui's list base): active leads by default,
      # newest first
      class Leads < Partitia::Ui::List
        ALL = "all".freeze

        text :q, scope: :search, label: "appwork_crm.filters.search", placeholder: "appwork_crm.leads.search"
        select :status, label: "appwork_crm.columns.status", blank: "appwork_crm.leads.active",
                        choices: -> { Lead.statuses.keys.map { |s| [ s, I18n.t("appwork_crm.leads.statuses.#{s}") ] } << [ ALL, I18n.t("appwork_crm.filters.all") ] },
                        apply: ->(leads, status) { status == ALL ? leads : leads.where(status: status) },
                        otherwise: ->(leads) { leads.active }
        select :source, label: "appwork_crm.columns.source", choices: -> { Lead::SOURCES.map { |s| [ s, I18n.t("appwork_crm.leads.sources.#{s}") ] } }
        owner :owner, label: "appwork_crm.columns.owner"
        date_range :created, column: :created_at, label: "appwork_crm.columns.created"

        sort :name, :last_name, :first_name
        sort :company, :company_name, if: -> { Appwork::Crm.companies? }
        sort :email, :email
        sort :source, :source
        sort :status, :status
        sort :created, :created_at
        default_sort "-created"
      end
    end
  end
end
