module Appwork
  module Gtd
    module Views
      # gtd's screens: partitia-ui's View, gtd's list tabs above the page header, and the
      # field helpers the forms share
      class Base < Partitia::Ui::View
        PROJECT_BADGES = { "active" => :success, "someday" => :sky, "done" => :primary, "dropped" => :gray }.freeze

        private

        # Which tab is current (:inbox, :next, :waiting, :someday, :projects, :review, :done)
        def current_tab = nil

        # { inbox: n }: the count beside the Inbox tab
        def counts = @counts || {}

        def gtd_header(title, description: nil, &actions)
          render SectionNav.new(current: current_tab, inbox_count: counts[:inbox])
          page_header(title, description: description, &actions)
        end

        def date(value) = value && I18n.l(value.to_date, format: :long)

        def muted(text = "—") = span(class: "text-muted-foreground") { text }

        def project_badge(status) = Badge(variant: PROJECT_BADGES.fetch(status.to_s, :outline), size: :sm) { t("appwork_gtd.projects.statuses.#{status}") }

        # A list of actions in a card, or what to say when there are none
        def action_list(actions, empty:, **opts)
          Card(class: "overflow-hidden") do
            if actions.empty?
              p(class: "px-5 py-10 text-center text-sm text-muted-foreground") { empty }
            else
              ul(class: "divide-y divide-border", data: { gtd: "actions" }) do
                actions.each { |action| render ActionItem.new(action: action, **opts) }
              end
            end
          end
        end

        def filter_pills(current:, options:)
          nav(class: "mb-4 flex flex-wrap gap-2", aria_label: t("appwork_gtd.filter")) do
            options.each do |value, label, href|
              active = current == value
              a(href: href, aria_current: (active ? "page" : nil),
                class: [ "rounded-full border px-3 py-1 text-sm transition-colors",
                         active ? "border-primary bg-primary text-primary-foreground" : "border-border hover:bg-accent" ]) { label }
            end
          end
        end

        def delete_button(path, confirm:)
          form_for_action(action: path, method: :delete, class: "inline", data: { turbo_confirm: confirm }) do
            Button(type: :submit, variant: :ghost, class: "text-destructive") { t("appwork_gtd.delete") }
          end
        end

        # --- forms ----------------------------------------------------------------------

        def form_errors(record)
          return if record.errors.empty?

          Alert(variant: :destructive, class: "mb-6", id: "form_errors") do
            AlertTitle { t("appwork_gtd.form.errors", count: record.errors.count) }
            AlertDescription do
              ul(class: "list-disc pl-5") { record.errors.full_messages.each { |message| li { message } } }
            end
          end
        end

        # A labelled control; `name` defaults to the record's param (gtd_action[title])
        def field(record, attr, label: nil, name: nil, id: nil, &control)
          id ||= "#{param_key(record)}_#{attr}"
          errors = record.errors[attr]
          div(class: "space-y-2") do
            label(for: id, class: "text-sm font-medium leading-none") { label || record.class.human_attribute_name(attr) }
            control.call(id, name || "#{param_key(record)}[#{attr}]", errors.any?)
            p(class: "text-sm text-destructive") { errors.to_sentence.upcase_first } if errors.any?
          end
        end

        def text_field(record, attr, type: :text, required: false, **opts)
          field(record, attr, **opts) do |id, name, invalid|
            Input(type: type, id: id, name: name, value: input_value(record.public_send(attr)), required: required,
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

        # NativeSelect's wrapper is w-fit: stretch it to the field
        def full_width(&) = div(class: "[&>div]:w-full", &)

        def form_actions(cancel:)
          div(class: "flex items-center gap-2 pt-2") do
            Button(type: :submit) { t("appwork_gtd.form.save") }
            Link(href: cancel, variant: :ghost) { t("appwork_gtd.form.cancel") }
          end
        end

        # params[:action] is Rails' own (the controller action), so an Action posts as gtd_action
        def param_key(record) = record.is_a?(Action) ? ActionsController::PARAM_KEY.to_s : record.model_name.param_key

        def input_value(value)
          case value
          when Date then value.iso8601
          else value&.to_s
          end
        end

        def context_choices(contexts) = contexts.map { |c| [ c.id, c.name ] }

        def project_choices(projects) = projects.map { |p| [ p.id, p.name ] }
      end
    end
  end
end
