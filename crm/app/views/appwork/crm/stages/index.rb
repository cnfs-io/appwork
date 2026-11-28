module Appwork
  module Crm
    module Views
      module Stages
        # The pipeline: its stages in order, each renamed or given another kind in place, moved
        # up or down, or deleted (refused, with the reason, while a deal is at it); a stage
        # added below. Plain forms, each landing back here.
        class Index < Base
          def initialize(stages:, deal_counts:, new_stage:)
            @stages = stages
            @deal_counts = deal_counts
            @new_stage = new_stage
          end

          def view_template
            crm_header(t("appwork_crm.stages.title"), description: t("appwork_crm.stages.description"))

            div(class: "max-w-3xl space-y-6") do
              Card(class: "overflow-hidden") do
                ol(id: "stages", class: "divide-y divide-border") do
                  @stages.each_with_index { |stage, i| row(stage, first: i.zero?, last: i == @stages.size - 1) }
                end
              end
              add_card
            end
          end

          private

          def section = :stages

          def page_title = t("appwork_crm.stages.title")

          def kind_options = Stage.kinds.keys.map { |kind| [ kind, kind_label(kind) ] }

          def row(stage, first:, last:)
            li(id: dom_id(stage), class: "flex flex-wrap items-center gap-3 px-4 py-3") do
              span(class: "w-6 text-sm tabular-nums text-muted-foreground") { stage.position.to_s }
              form_for_action(action: appwork_crm.stage_path(stage), method: :patch, class: "flex flex-1 flex-wrap items-center gap-2") do
                label(for: "stage_#{stage.id}_name", class: "sr-only") { t("appwork_crm.columns.name") }
                Input(type: :text, id: "stage_#{stage.id}_name", name: "stage[name]", value: stage.name, required: true, autocomplete: "off", class: "w-48")
                label(for: "stage_#{stage.id}_kind", class: "sr-only") { t("appwork_crm.stages.kind") }
                NativeSelect(id: "stage_#{stage.id}_kind", name: "stage[kind]") do
                  kind_options.each { |kind, text| option(value: kind, selected: stage.kind == kind) { text } }
                end
                Button(type: :submit, variant: :outline, size: :sm) { t("appwork_crm.form.save") }
              end
              span(class: "w-20 text-right text-sm tabular-nums text-muted-foreground") { t("appwork_crm.deals.count", count: @deal_counts[stage.id] || 0) }
              div(class: "flex items-center gap-1") do
                move_button(stage, "up", disabled: first)
                move_button(stage, "down", disabled: last)
                delete_button(appwork_crm.stage_path(stage), confirm: t("appwork_crm.confirm_delete", name: stage.name))
              end
            end
          end

          def move_button(stage, direction, disabled:)
            form_for_action(action: appwork_crm.move_stage_path(stage), method: :patch, class: "inline") do
              input(type: "hidden", name: "direction", value: direction, autocomplete: "off")
              Button(type: :submit, variant: :ghost, size: :sm, disabled: disabled, aria_label: t("appwork_crm.stages.move_#{direction}"),
                     data: { crm_move: direction }) { direction == "up" ? "↑" : "↓" }
            end
          end

          def add_card
            Card(id: "new_stage") do
              CardHeader do
                CardTitle(class: "text-base") { t("appwork_crm.stages.new") }
                CardDescription { t("appwork_crm.stages.new_description") }
              end
              CardContent do
                form_errors(@new_stage)
                form_for_action(action: appwork_crm.stages_path, id: "stage_form", class: "flex flex-wrap items-end gap-3") do
                  div(class: "flex-1") { text_field(@new_stage, :name, required: true) }
                  select_field(@new_stage, :kind, kind_options, label: t("appwork_crm.stages.kind"))
                  Button(type: :submit) { t("appwork_crm.add") }
                end
              end
            end
          end
        end
      end
    end
  end
end
