module Appwork
  module Crm
    module Views
      module Deals
        # A deal: its details and activity on the left; on the right its stage (one click to
        # move it) and whom it is with (its contact, and its company in company mode)
        class Show < Base
          def initialize(deal:, stages:, activities:, tasks:, owners:)
            @deal = deal
            @stages = stages
            @activities = activities
            @tasks = tasks
            @owners = owners
          end

          def view_template
            crm_header(@deal.name, description: money(@deal.amount)) do
              Link(href: appwork_crm.edit_deal_path(@deal), variant: :outline) { t("appwork_crm.edit") }
              delete_button(appwork_crm.deal_path(@deal), confirm: t("appwork_crm.confirm_delete", name: @deal.name))
            end

            div(class: "grid gap-6 lg:grid-cols-3") do
              div(class: "space-y-6 lg:col-span-2") do
                details(rows, record: @deal)
                render ActivityFeed.new(subject: @deal, activities: @activities)
                record_history(@deal)
              end
              div(class: "space-y-6") do
                stages_card
                render TaskCard.new(subject: @deal, tasks: @tasks, owners: @owners)
                party_card(:contact, @deal.contact, [ @deal.contact&.title, @deal.contact&.email ])
                party_card(:company, @deal.account, [ @deal.account&.industry, @deal.account&.website ]) if companies?
              end
            end
          end

          private

          def section = :deals

          def page_title = @deal.name

          # The pipeline's stages as a column of buttons, the current one marked; each a PATCH
          # to stage with its stage_id
          def stages_card
            Card(id: "stages") do
              CardHeader { CardTitle(class: "text-base") { t("appwork_crm.columns.stage") } }
              CardContent(class: "space-y-2") do
                @stages.each do |stage|
                  current = stage.id == @deal.stage_id
                  form_for_action(action: appwork_crm.stage_deal_path(@deal), method: :patch) do
                    input(type: "hidden", name: "stage_id", value: stage.id, autocomplete: "off")
                    Button(type: :submit, size: :sm, variant: (current ? :primary : :outline), disabled: current, class: "w-full justify-start",
                           aria_current: (current ? "step" : nil), data: { crm_stage: stage.id.to_s }) { stage.name }
                  end
                end
              end
            end
          end

          # Whom the deal is with: a card linking the contact or company, with a line about it
          def party_card(key, record, lines)
            Card(id: "deal_#{key}") do
              CardHeader { CardTitle(class: "text-base") { t("appwork_crm.columns.#{key}") } }
              CardContent(class: "space-y-1 text-sm") do
                if record
                  p { a(href: appwork_crm.polymorphic_path(record), class: "font-medium hover:underline") { record.to_s } }
                  lines.compact_blank.each { |line| p(class: "text-muted-foreground") { line } }
                else
                  p(class: "text-muted-foreground") { t("appwork_crm.deals.no_#{key}") }
                end
              end
            end
          end

          def rows
            {
              t("appwork_crm.columns.stage") => -> { stage_badge(@deal.stage) },
              t("appwork_crm.columns.amount") => money(@deal.amount),
              t("appwork_crm.columns.expected_close") => date(@deal.expected_close_on),
              t("appwork_crm.columns.closed") => date(@deal.closed_at),
              t("appwork_crm.columns.owner") => @deal.owner_label,
              t("appwork_crm.columns.notes") => @deal.notes
            }
          end
        end
      end
    end
  end
end
