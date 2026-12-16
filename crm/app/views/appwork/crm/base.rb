module Appwork
  module Crm
    module Views
      # crm's screens: partitia-ui's View, crm's section tabs above the page header, and the
      # field, detail and badge helpers the screens share
      class Base < Partitia::Ui::View
        include Formatting

        # Stages are data: won and lost by kind; open stages cycle through these by position
        OPEN_STAGE_BADGES = %i[sky indigo amber violet teal fuchsia].freeze
        CLOSING_STAGE_BADGES = { "won" => :success, "lost" => :destructive }.freeze
        STATUS_BADGES = { "open" => :sky, "contacted" => :indigo, "qualified" => :success, "disqualified" => :gray, "converted" => :primary }.freeze

        private

        # Which tab is current (:dashboard, :tasks, :leads, :contacts, :companies, :deals, :stages)
        def section = nil

        # The term the section tabs' search box shows (the search screen's)
        def search_term = nil

        def crm_header(title, description: nil, &actions)
          render SectionNav.new(current: section, q: search_term)
          page_header(title, description: description, &actions)
        end

        def companies? = Appwork::Crm.companies?

        def date(value) = value && I18n.l(value.to_date, format: :long)

        def kind_label(kind) = t("appwork_crm.stages.kinds.#{kind}")

        def status_label(status) = t("appwork_crm.leads.statuses.#{status}")

        def stage_badge(stage) = Badge(variant: stage_variant(stage), size: :sm) { stage.name }

        def stage_variant(stage)
          return CLOSING_STAGE_BADGES.fetch(stage.kind, :outline) if stage.closing?

          OPEN_STAGE_BADGES[(stage.position - 1) % OPEN_STAGE_BADGES.size]
        end

        def status_badge(status) = Badge(variant: STATUS_BADGES.fetch(status.to_s, :outline), size: :sm) { status_label(status) }

        def muted(text = "—") = span(class: "text-muted-foreground") { text }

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

        # Filter pills (status or stage): `current` nil is the first, "all active" pill
        def filter_pills(path_for, current:, options:, default_label:)
          nav(class: "mb-4 flex flex-wrap gap-2", aria_label: t("appwork_crm.filter")) do
            pill(path_for.call(nil), default_label, current.nil?)
            options.each { |value, label| pill(path_for.call(value), label, current == value) }
          end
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

        def pill(href, label, active)
          a(href: href, aria_current: (active ? "page" : nil),
            class: [ "rounded-full border px-3 py-1 text-sm transition-colors",
                     active ? "border-primary bg-primary text-primary-foreground" : "border-border hover:bg-accent" ]) { label }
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

        def delete_button(path, confirm:)
          form_for_action(action: path, method: :delete, class: "inline", data: { turbo_confirm: confirm }) do
            Button(type: :submit, variant: :ghost, class: "text-destructive") { t("appwork_crm.delete") }
          end
        end

        # --- forms ----------------------------------------------------------------------

        # The record's errors above the form (422)
        def form_errors(record)
          return if record.errors.empty?

          Alert(variant: :destructive, class: "mb-6", id: "form_errors") do
            AlertTitle { t("appwork_crm.form.errors", count: record.errors.count) }
            AlertDescription do
              ul(class: "list-disc pl-5") { record.errors.full_messages.each { |message| li { message } } }
            end
          end
        end

        def field(record, attr, label: nil, hint: nil, &control)
          id = field_id(record, attr)
          errors = record.errors[attr]
          div(class: "space-y-2") do
            label(for: id, class: "text-sm font-medium leading-none") { label || record.class.human_attribute_name(attr) }
            control.call(id, field_name(record, attr), errors.any?)
            p(class: "text-sm text-destructive") { errors.to_sentence.upcase_first } if errors.any?
            p(class: "text-xs text-muted-foreground") { hint } if hint
          end
        end

        def text_field(record, attr, type: :text, required: false, step: nil, **opts)
          field(record, attr, **opts) do |id, name, invalid|
            Input(type: type, id: id, name: name, value: input_value(record.public_send(attr)), required: required, step: step,
                  autocomplete: "off", aria_invalid: (invalid ? "true" : nil), class: (invalid ? "border-destructive" : nil))
          end
        end

        def text_area(record, attr, rows: 4, **opts)
          field(record, attr, **opts) do |id, name, _invalid|
            Textarea(id: id, name: name, rows: rows) { record.public_send(attr) }
          end
        end

        # choices: [[value, label], ...]; blank: the empty option's label, or nil for none
        def select_field(record, attr, choices, blank: nil, **opts)
          current = record.public_send(attr).to_s
          field(record, attr, **opts) do |id, name, _invalid|
            full_width do
              NativeSelect(id: id, name: name) do
                option(value: "") { blank } if blank
                choices.each { |value, text| option(value: value, selected: current == value.to_s) { text } }
              end
            end
          end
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

        # NativeSelect's wrapper is w-fit: stretch it to the field
        def full_width(&) = div(class: "[&>div]:w-full", &)

        # The host's fields for the record's form (partitia-ui's host fields, support D9), after
        # crm's own, drawn with crm's inputs
        def host_form_slot(record)
          fields = host_form_fields(record)
          return if fields.empty?

          div(class: "grid gap-4 sm:grid-cols-2", data: { crm: "host_fields" }) do
            fields.each { |field| field.type == :textarea ? text_area(record, field.name) : text_field(record, field.name, type: field.type) }
          end
        end

        def form_actions(cancel:)
          div(class: "flex items-center gap-2 pt-2") do
            Button(type: :submit) { t("appwork_crm.form.save") }
            Link(href: cancel, variant: :ghost) { t("appwork_crm.form.cancel") }
          end
        end

        # What an input shows: decimals in plain notation (not BigDecimal's 0.1e4), dates as ISO
        def input_value(value)
          case value
          when BigDecimal then value.to_s("F").delete_suffix(".0")
          when Date then value.iso8601
          else value&.to_s
          end
        end

        def param_key(record) = record.model_name.param_key

        def field_id(record, attr) = "#{param_key(record)}_#{attr}"

        def field_name(record, attr) = "#{param_key(record)}[#{attr}]"
      end
    end
  end
end
