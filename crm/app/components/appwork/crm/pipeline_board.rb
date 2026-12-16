module Appwork
  module Crm
    # A board of columns side by side, each a header (a badge title, a summary line, an optional
    # note) over a stack of cards; on a phone the columns scroll sideways inside the board,
    # snapping to each. Generic on purpose (no crm records, no queries): columns are plain
    # Column data and `card` is a callable turning one card item into something to render, so
    # it can move to partitia-ui as a shared board (gtd's Kanban).
    class PipelineBoard < Partitia::Ui::Component
      # id: the column's key (data-board-column); variant: the title badge's; summary: the line
      # under it (counts, totals); note: what the column covers, when it is not everything;
      # cards: the items; more: [label, href] for what the column leaves out, or nil
      Column = Data.define(:id, :title, :variant, :summary, :note, :cards, :more) do
        def initialize(id:, title:, cards:, variant: :outline, summary: nil, note: nil, more: nil) = super
      end

      def initialize(columns:, card:, label:, empty_label:, id: "board")
        @columns = columns
        @card = card
        @label = label
        @empty_label = empty_label
        @id = id
      end

      # `relative`: an absolute (sr-only) element in a card must not widen the page from inside
      # the scroller. No hover prefetch (Turbo's) on its many links.
      def view_template
        div(id: @id, role: "region", aria_label: @label, tabindex: "0", data: { turbo_prefetch: "false" },
            class: "relative -mx-1 flex snap-x snap-mandatory gap-4 overflow-x-auto px-1 pb-4 focus-visible:outline-none") do
          @columns.each { |column| column(column) }
        end
      end

      private

      def column(column)
        section(class: "flex w-[85%] max-w-80 shrink-0 snap-start flex-col rounded-lg border border-border bg-muted/40 sm:w-72",
                aria_label: column.title, data: { board_column: column.id.to_s }) do
          header(class: "space-y-1 border-b border-border px-3 py-2") do
            div(class: "flex items-center justify-between gap-2") do
              h2(class: "min-w-0 truncate") { Badge(variant: column.variant, size: :sm) { column.title } }
              span(class: "shrink-0 text-sm font-medium tabular-nums", data: { board_count: "" }) { column.cards.size.to_s }
            end
            p(class: "text-xs tabular-nums text-muted-foreground", data: { board_summary: "" }) { column.summary } if column.summary
            p(class: "text-xs text-muted-foreground", data: { board_note: "" }) { column.note } if column.note
          end
          div(class: "flex flex-1 flex-col gap-2 p-2") do
            p(class: "px-1 py-4 text-center text-xs text-muted-foreground") { @empty_label } if column.cards.empty?
            column.cards.each { |item| render @card.call(item) }
            more(*column.more) if column.more
          end
        end
      end

      def more(label, href)
        a(href: href, class: "px-1 py-1 text-center text-xs text-muted-foreground hover:text-foreground hover:underline",
          data: { board_more: "" }) { label }
      end
    end
  end
end
