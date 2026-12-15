module Appwork
  module Crm
    # A deal on the pipeline board: its name, whom it is with, amount, owner and expected close
    # (marked when an open deal is past it), a mark when it has overdue tasks; and moving it
    # without JavaScript: ← and → to the neighbouring stages and a "move to" select, each a
    # plain form PATCHing the deal's stage and coming back to return_to
    class DealCard < Partitia::Ui::Component
      include Formatting

      # stages: the pipeline in order; companies: show the company (company mode)
      def initialize(deal:, stages:, return_to:, overdue_tasks: false, companies: true, today: Date.current)
        @deal = deal
        @stages = stages
        @return_to = return_to
        @overdue_tasks = overdue_tasks
        @companies = companies
        @today = today
      end

      def view_template
        article(id: dom_id(@deal), class: "rounded-md border border-border bg-card p-3 text-sm shadow-xs", data: { crm_deal: @deal.id.to_s }) do
          div(class: "flex items-start justify-between gap-2") do
            a(href: appwork_crm.deal_path(@deal), class: "min-w-0 font-medium leading-snug hover:underline") { @deal.name }
            span(class: "shrink-0 tabular-nums") { money(@deal.amount) }
          end
          parties
          meta
          moves
        end
      end

      private

      # The company (company mode) and the contact, each linked
      def parties
        company = @deal.account if @companies
        contact = @deal.contact
        return unless company || contact

        p(class: "mt-1 truncate text-xs text-muted-foreground", data: { crm_parties: "" }) do
          party(company) if company
          plain " · " if company && contact
          party(contact) if contact
        end
      end

      def party(record) = a(href: appwork_crm.polymorphic_path(record), class: "hover:text-foreground hover:underline") { record.to_s }

      def meta
        div(class: "mt-2 flex flex-wrap items-center gap-x-3 gap-y-1 text-xs text-muted-foreground") do
          span { @deal.owner_label } if @deal.owner_label
          close_date
          span(class: "font-medium text-destructive", data: { crm_overdue_tasks: "" }) { "! #{t('appwork_crm.board.overdue_tasks')}" } if @overdue_tasks
        end
      end

      def close_date
        on = @deal.closed_at&.to_date || @deal.expected_close_on
        return unless on

        if @deal.open? && on < @today
          span(class: "font-medium text-destructive", data: { crm_past_due: "" }) { t("appwork_crm.board.past_due", on: short(on)) }
        else
          span { @deal.closed_at ? short(on) : t("appwork_crm.board.expected", on: short(on)) }
        end
      end

      def moves
        at = @stages.index { |stage| stage.id == @deal.stage_id }
        previous = @stages[at - 1] if at&.positive?
        following = @stages[at + 1] if at

        div(class: "mt-3 flex items-center gap-1 border-t border-border pt-2") do
          step(previous, "←", "previous") if previous
          move_select
          step(following, "→", "next") if following
        end
      end

      def step(stage, arrow, direction)
        stage_form(class: (direction == "next" ? "ml-auto" : nil)) do
          input(type: "hidden", name: "stage_id", value: stage.id, autocomplete: "off")
          Button(type: :submit, variant: :ghost, size: :sm, class: "px-2", data: { crm_move: direction },
                 aria_label: t("appwork_crm.board.#{direction}", name: @deal.name, stage: stage.name), title: stage.name) { arrow }
        end
      end

      def move_select
        stage_form(class: "flex min-w-0 items-center gap-1") do
          label(for: "#{dom_id(@deal)}_stage", class: "sr-only") { t("appwork_crm.board.move_to", name: @deal.name) }
          NativeSelect(id: "#{dom_id(@deal)}_stage", name: "stage_id", size: :sm, class: "max-w-28 text-xs") do
            @stages.each { |stage| option(value: stage.id, selected: stage.id == @deal.stage_id) { stage.name } }
          end
          Button(type: :submit, variant: :outline, size: :sm, data: { crm_move: "select" }) { t("appwork_crm.board.move") }
        end
      end

      def stage_form(**, &fields)
        form_for_action(action: appwork_crm.stage_deal_path(@deal), method: :patch, **) do
          input(type: "hidden", name: "return_to", value: @return_to, autocomplete: "off")
          fields.call
        end
      end

      def short(date) = I18n.l(date, format: :short)
    end
  end
end
