module Appwork
  module Crm
    module Views
      module Deals
        # The pipeline board: a column per stage (DealBoard), its count and summed amount; won
        # and lost columns only recently closed deals, with a link to the rest. Mine / Everyone
        # by owner. Moving a card comes back here (return_to).
        class Board < Base
          def initialize(columns:, overdue_task_deal_ids:, stages:, mine:, return_to:)
            @columns = columns
            @overdue = overdue_task_deal_ids
            @stages = stages
            @mine = mine
            @return_to = return_to
          end

          def view_template
            crm_header(t("appwork_crm.board.title"), description: t("appwork_crm.board.description", days: days)) do
              view_switch(:board)
              Link(href: appwork_crm.new_deal_path, variant: :primary) { t("appwork_crm.deals.new") }
            end

            scope_pills
            render PipelineBoard.new(columns: @columns.map { |column| board_column(column) }, card: method(:card),
                                     label: t("appwork_crm.board.label"), empty_label: t("appwork_crm.board.empty"))
          end

          private

          def section = :deals

          def page_title = t("appwork_crm.board.title")

          def days = DealBoard.window_days

          def scope_pills
            nav(class: "mb-4 flex flex-wrap gap-2", aria_label: t("appwork_crm.board.scopes.label"), data: { crm: "scopes" }) do
              pill(appwork_crm.board_deals_path, t("appwork_crm.board.scopes.everyone"), !@mine)
              pill(appwork_crm.board_deals_path(scope: "mine"), t("appwork_crm.board.scopes.mine"), @mine)
            end
          end

          def board_column(column)
            stage = column.stage
            PipelineBoard::Column.new(
              id: stage.id, title: stage.name, variant: stage_variant(stage), cards: column.deals,
              summary: money(column.amount),
              note: (t("appwork_crm.board.window", days: days) if column.windowed?),
              more: ([ t("appwork_crm.board.more", count: column.older), appwork_crm.deals_path(stage: stage.id) ] if column.older.positive?)
            )
          end

          def card(deal)
            DealCard.new(deal: deal, stages: @stages, return_to: @return_to, overdue_tasks: @overdue.include?(deal.id), companies: companies?)
          end
        end
      end
    end
  end
end
