module Appwork
  module Crm
    module Views
      # crm's screens: partitia-ui's View (its form fields and view helpers), crm's section tabs
      # above the page header, and the detail, badge and owner helpers crm's screens share
      class Base < Partitia::Ui::View
        include Formatting

        # Stages are data: won and lost by kind; open stages cycle through these by position
        OPEN_STAGE_BADGES = %i[sky indigo amber violet teal fuchsia].freeze
        CLOSING_STAGE_BADGES = { "won" => :success, "lost" => :destructive }.freeze
        STATUS_BADGES = { "open" => :sky, "contacted" => :indigo, "qualified" => :success, "disqualified" => :gray, "converted" => :primary }.freeze

        private

        # Which tab is current (:dashboard, :tasks, :leads, :contacts, :companies, :deals, :stages)
        def section = nil

        # The shared helpers' words (form.save, delete, filter...) are crm's
        def i18n_scope = "appwork_crm"

        # The term the section tabs' search box shows (the search screen's)
        def search_term = nil

        def crm_header(title, description: nil, &actions)
          render SectionNav.new(current: section, q: search_term)
          page_header(title, description: description, &actions)
        end

        def companies? = Appwork::Crm.companies?

        def kind_label(kind) = t("appwork_crm.stages.kinds.#{kind}")

        def status_label(status) = t("appwork_crm.leads.statuses.#{status}")

        def stage_badge(stage) = Badge(variant: stage_variant(stage), size: :sm) { stage.name }

        def stage_variant(stage)
          return CLOSING_STAGE_BADGES.fetch(stage.kind, :outline) if stage.closing?

          OPEN_STAGE_BADGES[(stage.position - 1) % OPEN_STAGE_BADGES.size]
        end

        def status_badge(status) = Badge(variant: STATUS_BADGES.fetch(status.to_s, :outline), size: :sm) { status_label(status) }

        # A card of label/value rows; blank values show a dash. With the record, the host's fields
        # for it follow (partitia-ui's host fields, support D9)
        def details(rows, record: nil)
          rows = rows.merge(host_show_fields(record)) if record
          Card do
            CardContent(class: "pt-6") do
              dl(class: "grid gap-x-6 gap-y-4 sm:grid-cols-2") do
                rows.each do |label, value|
                  div do
                    dt(class: "text-xs font-medium uppercase tracking-wide text-muted-foreground") { label }
                    dd(class: "mt-1 text-sm") { value.present? ? (value.is_a?(Proc) ? value.call : plain(value.to_s)) : muted }
                  end
                end
              end
            end
          end
        end

        # --- lists (Lists::*, partitia-ui's list base: filters, sort and page in the URL) ---

        # The list on RubyUI's DataTable (partitia-ui's ListTable): search, filters, the table
        # (yielded the ListTable: table.sort_head(key, label) for a column header), pages
        def list_table(id, note: nil, &) = render(Partitia::Ui::ListTable.new(list: @list, id: id, note: note), &)

        # The empty list's row: `empty` when nothing is filtered, else that nothing matches
        def empty_list_row(cols, empty)
          empty_row(cols, @list.filtered? ? t("appwork_crm.filters.no_match") : empty)
        end

        # The deals' List / Board switch
        def view_switch(current)
          nav(class: "inline-flex rounded-md border border-border p-0.5", aria_label: t("appwork_crm.deals.views.label"), data: { crm: "views" }) do
            { list: appwork_crm.deals_path, board: appwork_crm.board_deals_path }.each do |key, href|
              active = key == current
              a(href: href, aria_current: (active ? "page" : nil), data: { crm_view: key.to_s },
                class: [ "rounded px-3 py-1 text-sm transition-colors",
                         active ? "bg-primary text-primary-foreground" : "text-muted-foreground hover:bg-accent hover:text-foreground" ]) do
                t("appwork_crm.deals.views.#{key}")
              end
            end
          end
        end

        def empty_row(cols, text)
          TableRow { TableCell(colspan: cols, class: "py-10 text-center text-muted-foreground") { text } }
        end

        # Who made the record and who last changed it, and when (Recorded); records from before
        # anyone was recorded (or from the console) say only when
        def record_history(record)
          parts = [ change_note(:created, record.creator_label, record.created_at) ]
          parts << change_note(:updated, record.updater_label, record.updated_at) if record.updated_at > record.created_at + 1
          p(id: "record_history", class: "text-xs text-muted-foreground") { parts.join(" · ") }
        end

        def change_note(what, by, at)
          by ? t("appwork_crm.history.#{what}_by", by: by, on: date(at)) : t("appwork_crm.history.#{what}", on: date(at))
        end

        # Who owns the record: only when the host offers more than the acting user
        def owner_field(record, owners)
          return if owners.size < 2

          current = (record.owner || owners.first)&.to_gid&.to_s
          div(class: "space-y-2") do
            label(for: "owner_gid", class: "text-sm font-medium leading-none") { t("appwork_crm.form.owner") }
            full_width do
              NativeSelect(id: "owner_gid", name: "owner_gid") do
                owners.each { |owner| option(value: owner.to_gid.to_s, selected: owner.to_gid.to_s == current) { Appwork::Crm.owner_label(owner) } }
              end
            end
          end
        end

        # The host's fields for the record's form (partitia-ui's host fields, support D9), after
        # crm's own, drawn with the shared inputs
        def host_form_slot(record)
          fields = host_form_fields(record)
          return if fields.empty?

          div(class: "grid gap-4 sm:grid-cols-2", data: { crm: "host_fields" }) do
            fields.each { |field| field.type == :textarea ? text_area(record, field.name) : text_field(record, field.name, type: field.type) }
          end
        end
      end
    end
  end
end
