module Appwork
  module Gtd
    module Views
      module Actions
        # One action. An inbox item shows how to clarify it (Clarify's outcomes); anything else
        # shows what it is, with edit, complete or reopen
        class Show < Base
          def initialize(action:, contexts:, projects:, counts: {})
            @action = action
            @contexts = contexts
            @projects = projects
            @counts = counts
          end

          def view_template
            gtd_header(@action.title, description: (@action.inbox? ? t("appwork_gtd.clarify.question") : status_label)) do
              Link(href: appwork_gtd.edit_action_path(@action), variant: :outline) { t("appwork_gtd.edit") }
              delete_button(appwork_gtd.action_path(@action), confirm: t("appwork_gtd.confirm_delete", title: @action.title))
            end

            p(class: "mb-6 max-w-2xl whitespace-pre-line text-sm") { @action.notes } if @action.notes.present?

            @action.inbox? ? clarify : summary
          end

          private

          def current_tab = { "inbox" => :inbox, "next" => :next, "waiting" => :waiting, "someday" => :someday, "done" => :done }[@action.status]

          def page_title = @action.title

          def status_label = t("appwork_gtd.actions.statuses.#{@action.status}")

          def summary
            Card(class: "max-w-2xl") do
              CardContent(class: "pt-6") do
                dl(class: "grid gap-x-6 gap-y-4 sm:grid-cols-2") do
                  row(:status, status_label)
                  row(:context, @action.context&.name)
                  row(:project, @action.project && -> { a(href: appwork_gtd.project_path(@action.project), class: "hover:underline") { @action.project.name } })
                  row(:waiting_for, @action.waiting_for) if @action.waiting?
                  row(:start_on, date(@action.start_on))
                  row(:due_on, date(@action.due_on))
                  row(:completed_at, date(@action.completed_at)) if @action.done?
                end
              end
              CardFooter(class: "gap-2") do
                if @action.done?
                  form_for_action(action: appwork_gtd.reopen_action_path(@action), method: :patch) { Button(type: :submit, variant: :outline) { t("appwork_gtd.actions.reopen") } }
                else
                  form_for_action(action: appwork_gtd.complete_action_path(@action), method: :patch) { Button(type: :submit) { t("appwork_gtd.actions.complete") } }
                end
              end
            end
          end

          def row(attr, value)
            div do
              dt(class: "text-xs font-medium uppercase tracking-wide text-muted-foreground") { Action.human_attribute_name(attr) }
              dd(class: "mt-1 text-sm") { value.present? ? (value.is_a?(Proc) ? value.call : plain(value.to_s)) : muted }
            end
          end

          # Is it actionable? Yes: a next action (or a project, or someone else's). No: someday, or trash.
          def clarify
            div(class: "grid gap-6 lg:grid-cols-2", id: "clarify") do
              Card do
                CardHeader do
                  CardTitle(class: "text-base") { t("appwork_gtd.clarify.next.title") }
                  CardDescription { t("appwork_gtd.clarify.next.description") }
                end
                CardContent do
                  clarify_form("next", class: "space-y-4") do
                    div(class: "grid gap-4 sm:grid-cols-2") do
                      select_field(@action, :context_id, context_choices(@contexts), blank: "—", label: Action.human_attribute_name(:context), name: "context_id", id: "clarify_context_id")
                      select_field(@action, :project_id, project_choices(@projects), blank: "—", label: Action.human_attribute_name(:project), name: "project_id", id: "clarify_project_id")
                      text_field(@action, :start_on, type: :date, name: "start_on", id: "clarify_start_on")
                      text_field(@action, :due_on, type: :date, name: "due_on", id: "clarify_due_on")
                    end
                    Button(type: :submit, class: "w-full", data: { gtd_clarify: "next" }) { t("appwork_gtd.clarify.next.submit") }
                  end
                end
              end

              div(class: "space-y-6") do
                Card do
                  CardHeader do
                    CardTitle(class: "text-base") { t("appwork_gtd.clarify.waiting.title") }
                    CardDescription { t("appwork_gtd.clarify.waiting.description") }
                  end
                  CardContent do
                    clarify_form("waiting", class: "flex items-center gap-2") do
                      label(for: "clarify_waiting_for", class: "sr-only") { Action.human_attribute_name(:waiting_for) }
                      Input(type: :text, id: "clarify_waiting_for", name: "waiting_for", required: true, autocomplete: "off",
                            placeholder: t("appwork_gtd.clarify.waiting.placeholder"), class: "flex-1")
                      Button(type: :submit, variant: :secondary, data: { gtd_clarify: "waiting" }) { t("appwork_gtd.clarify.waiting.submit") }
                    end
                  end
                end

                Card do
                  CardHeader { CardTitle(class: "text-base") { t("appwork_gtd.clarify.other") } }
                  CardContent(class: "grid gap-2 sm:grid-cols-2") do
                    %w[done project someday trash].each do |outcome|
                      clarify_form(outcome) do
                        Button(type: :submit, variant: (outcome == "trash" ? :destructive : :outline), class: "w-full", data: { gtd_clarify: outcome }) do
                          t("appwork_gtd.clarify.#{outcome}")
                        end
                      end
                    end
                  end
                end
              end
            end
          end

          def clarify_form(outcome, **attrs, &)
            form_for_action(action: appwork_gtd.clarify_action_path(@action), **attrs) do
              input(type: "hidden", name: "as", value: outcome, autocomplete: "off")
              yield
            end
          end
        end
      end
    end
  end
end
