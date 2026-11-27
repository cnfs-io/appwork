module Appwork
  module Crm
    # A record's activity, newest first, and the form that logs a new one (a plain post to
    # ActivitiesController, which lands back on the record)
    class ActivityFeed < Partitia::Ui::Component
      KIND_BADGES = { "note" => :outline, "call" => :sky, "email" => :indigo, "meeting" => :amber }.freeze

      def initialize(subject:, activities:)
        @subject = subject
        @activities = activities
      end

      def view_template
        Card(id: "activity") do
          CardHeader do
            CardTitle(class: "text-base") { t("appwork_crm.activities.title") }
          end
          CardContent(class: "space-y-6") do
            log_form
            if @activities.empty?
              p(class: "text-sm text-muted-foreground") { t("appwork_crm.activities.empty") }
            else
              ol(class: "space-y-4", data: { crm: "activities" }) { @activities.each { |activity| item(activity) } }
            end
          end
        end
      end

      private

      def log_form
        form_for_action(action: appwork_crm.activities_path, id: "new_activity", class: "space-y-2") do
          input(type: "hidden", name: "activity[subject_type]", value: @subject.class.name, autocomplete: "off")
          input(type: "hidden", name: "activity[subject_id]", value: @subject.id, autocomplete: "off")
          label(for: "activity_body", class: "sr-only") { t("appwork_crm.activities.body") }
          Textarea(id: "activity_body", name: "activity[body]", rows: 2, required: true, placeholder: t("appwork_crm.activities.placeholder"))
          div(class: "flex items-center gap-2") do
            label(for: "activity_kind", class: "sr-only") { t("appwork_crm.activities.kind") }
            NativeSelect(id: "activity_kind", name: "activity[kind]") do
              Activity.kinds.each_key { |kind| option(value: kind) { t("appwork_crm.activities.kinds.#{kind}") } }
            end
            Button(type: :submit, variant: :secondary) { t("appwork_crm.activities.submit") }
          end
        end
      end

      def item(activity)
        li(id: dom_id(activity), class: "flex gap-3") do
          div(class: "pt-0.5") { Badge(variant: KIND_BADGES.fetch(activity.kind, :outline), size: :sm) { t("appwork_crm.activities.kinds.#{activity.kind}") } }
          div(class: "min-w-0 flex-1") do
            p(class: "whitespace-pre-line break-words text-sm") { activity.body }
            p(class: "mt-1 text-xs text-muted-foreground") do
              plain [ activity.author_label, I18n.l(activity.occurred_at, format: :short) ].compact.join(" · ")
            end
          end
          form_for_action(action: appwork_crm.activity_path(activity), method: :delete) do
            button(type: "submit", class: "text-xs text-muted-foreground hover:text-destructive", aria_label: t("appwork_crm.delete")) { "×" }
          end
        end
      end
    end
  end
end
