module Appwork
  module Gtd
    module Views
      module Contexts
        # The owner's contexts in order: rename or reorder each in place, remove it, add one
        class Index < Base
          def initialize(contexts:, action_counts:, context:, counts: {})
            @contexts = contexts
            @action_counts = action_counts
            @context = context
            @counts = counts
          end

          def view_template
            gtd_header(t("appwork_gtd.contexts.title"), description: t("appwork_gtd.contexts.description"))

            Card(class: "max-w-2xl overflow-hidden") do
              ul(class: "divide-y divide-border", id: "contexts") { @contexts.each { |context| row(context) } }
              p(class: "px-5 py-6 text-sm text-muted-foreground") { t("appwork_gtd.contexts.empty") } if @contexts.empty?
              div(class: "border-t border-border bg-muted/30 px-5 py-4") do
                form_for_action(action: appwork_gtd.contexts_path, id: "new_context", class: "flex items-center gap-2") do
                  label(for: "context_name", class: "sr-only") { Context.human_attribute_name(:name) }
                  Input(type: :text, id: "context_name", name: "context[name]", required: true, autocomplete: "off",
                        placeholder: t("appwork_gtd.contexts.placeholder"), class: "flex-1")
                  Button(type: :submit, variant: :secondary) { t("appwork_gtd.contexts.add") }
                end
              end
            end
          end

          private

          def current_tab = :next

          def page_title = t("appwork_gtd.contexts.title")

          def row(context)
            li(id: dom_id(context), class: "flex items-center gap-2 px-5 py-3") do
              form_for_action(action: appwork_gtd.context_path(context), method: :patch, class: "flex flex-1 items-center gap-2") do
                label(for: "context_#{context.id}_position", class: "sr-only") { Context.human_attribute_name(:position) }
                Input(type: :number, id: "context_#{context.id}_position", name: "context[position]", value: context.position.to_s, class: "w-16")
                label(for: "context_#{context.id}_name", class: "sr-only") { Context.human_attribute_name(:name) }
                Input(type: :text, id: "context_#{context.id}_name", name: "context[name]", value: context.name, required: true, autocomplete: "off", class: "flex-1")
                Button(type: :submit, variant: :ghost, size: :sm) { t("appwork_gtd.form.save") }
              end
              span(class: "w-20 text-right text-xs tabular-nums text-muted-foreground") { t("appwork_gtd.contexts.open_actions", count: @action_counts.fetch(context.id, 0)) }
              delete_button(appwork_gtd.context_path(context), confirm: t("appwork_gtd.contexts.confirm_delete", title: context.name))
            end
          end
        end
      end
    end
  end
end
