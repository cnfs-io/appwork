module Appwork
  module Crm
    module Lists
      # The companies list's filters and sort (partitia-ui's list base): by name
      class Companies < Partitia::Ui::List
        text :q, scope: :search, label: "appwork_crm.filters.search", placeholder: "appwork_crm.companies.search"
        select :industry, label: "appwork_crm.columns.industry",
                          choices: -> { Company.where.not(industry: [ nil, "" ]).distinct.order(:industry).pluck(:industry).map { |i| [ i, i ] } }
        owner :owner, label: "appwork_crm.columns.owner"
        date_range :created, column: :created_at, label: "appwork_crm.columns.created"

        sort :name, :name
        sort :industry, :industry
        sort :created, :created_at
        default_sort "name"
      end
    end
  end
end
