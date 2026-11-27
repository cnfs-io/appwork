module Appwork
  module Crm
    module Views
      module Deals
        # A deal: its stage (one click to move it), who it is with, and its activity
        class Show < Base
          def initialize(deal:, activities:)
            @deal = deal
            @activities = activities
          end

          def view_template
            crm_header(@deal.name, description: money(@deal.amount)) do
              Link(href: appwork_crm.edit_deal_path(@deal), variant: :outline) { t("appwork_crm.edit") }
              delete_button(appwork_crm.deal_path(@deal), confirm: t("appwork_crm.confirm_delete", name: @deal.name))
            end

            stages

            div(class: "grid gap-6 lg:grid-cols-3") do
              div(class: "space-y-6 lg:col-span-2") do
                details(rows)
                render ActivityFeed.new(subject: @deal, activities: @activities)
              end
            end
          end

          private

          def section = :deals

          def page_title = @deal.name

          # The stages as a row of buttons, the current one marked; each a PATCH to stage
          def stages
            div(class: "mb-6 flex flex-wrap items-center gap-2", id: "stages") do
              Deal.stages.each_key do |stage|
                current = stage == @deal.stage
                form_for_action(action: appwork_crm.stage_deal_path(@deal), method: :patch) do
                  input(type: "hidden", name: "stage", value: stage, autocomplete: "off")
                  Button(type: :submit, size: :sm, variant: (current ? :primary : :outline), disabled: current,
                         aria_current: (current ? "step" : nil), data: { crm_stage: stage }) { stage_label(stage) }
                end
              end
            end
          end

          def rows
            rows = {
              t("appwork_crm.columns.stage") => -> { stage_badge(@deal.stage) },
              t("appwork_crm.columns.amount") => money(@deal.amount),
              t("appwork_crm.columns.contact") => @deal.contact && -> { a(href: appwork_crm.contact_path(@deal.contact), class: "hover:underline") { @deal.contact.name } }
            }
            if companies?
              account = @deal.account
              rows[t("appwork_crm.columns.company")] = account && -> { a(href: appwork_crm.company_path(account), class: "hover:underline") { account.name } }
            end
            rows.merge(
              t("appwork_crm.columns.expected_close") => date(@deal.expected_close_on),
              t("appwork_crm.columns.closed") => date(@deal.closed_at),
              t("appwork_crm.columns.owner") => @deal.owner_label,
              t("appwork_crm.columns.notes") => @deal.notes
            )
          end
        end
      end
    end
  end
end
