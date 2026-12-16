module Appwork
  module Crm
    module Lists
      # The deals list's filters and sort (partitia-ui's list base): open deals by default,
      # most recently changed first. A stage (by id) shows only that stage, closing ones
      # included; won and lost every stage of that kind.
      class Deals < Partitia::Ui::List
        ALL = "all".freeze
        KINDS = %w[won lost].freeze

        text :q, scope: :search, label: "appwork_crm.filters.search", placeholder: "appwork_crm.deals.search"
        select :stage, label: "appwork_crm.columns.stage", blank: "appwork_crm.deals.open",
                       choices: lambda {
                         Stage.ordered.pluck(:id, :name) + KINDS.map { |k| [ k, I18n.t("appwork_crm.deals.kinds.#{k}") ] } << [ ALL, I18n.t("appwork_crm.filters.all") ]
                       },
                       apply: lambda { |deals, stage|
                         next deals if stage == ALL
                         next deals.public_send(stage) if KINDS.include?(stage)

                         deals.where(stage_id: stage)
                       },
                       otherwise: ->(deals) { deals.open }
        select :company, column: :company_id, label: "appwork_crm.columns.company", if: -> { Appwork::Crm.companies? },
                         choices: -> { Company.by_name.pluck(:id, :name) }
        owner :owner, label: "appwork_crm.columns.owner"
        date_range :close, column: :expected_close_on, label: "appwork_crm.columns.expected_close"

        sort :name, :name
        sort :stage, using: ->(deals, dir) { deals.order(Lists.by_associated(Stage, :position, Deal.arel_table[:stage_id], dir)) }
        sort :amount, :amount
        sort :close, :expected_close_on
        sort :updated, :updated_at
        default_sort "-updated"
      end
    end
  end
end
