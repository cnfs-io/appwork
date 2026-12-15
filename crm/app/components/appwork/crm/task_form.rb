module Appwork
  module Crm
    # The quick add: a title, a due day, whom it is for (when the host offers more than the
    # acting user) and, on My tasks, what it is about. On a record the subject is preset.
    class TaskForm < Partitia::Ui::Component
      # subject: the record it is about (a record's card), or nil with `subjects` ({ leads: [...],
      # contacts: [...], ... }) to choose from (My tasks)
      def initialize(owners:, return_to:, subject: nil, subjects: nil)
        @owners = owners
        @return_to = return_to
        @subject = subject
        @subjects = subjects
      end

      def view_template
        form_for_action(action: appwork_crm.tasks_path, id: "new_task", class: "space-y-2") do
          input(type: "hidden", name: "return_to", value: @return_to, autocomplete: "off")
          input(type: "hidden", name: "subject_gid", value: @subject.to_gid.to_s, autocomplete: "off") if @subject
          label(for: "task_title", class: "sr-only") { t("appwork_crm.tasks.form.title") }
          Input(type: :text, id: "task_title", name: "task[title]", required: true, autocomplete: "off", placeholder: t("appwork_crm.tasks.form.placeholder"))
          div(class: "flex flex-wrap items-center gap-2") do
            due_field
            assignee_field
            subject_field
            Button(type: :submit, variant: :secondary) { t("appwork_crm.tasks.form.submit") }
          end
        end
      end

      private

      def due_field
        label(for: "task_due_on", class: "sr-only") { t("appwork_crm.tasks.form.due_on") }
        Input(type: :date, id: "task_due_on", name: "task[due_on]", class: "w-auto", title: t("appwork_crm.tasks.form.due_on"))
      end

      def assignee_field
        return if @owners.size < 2

        label(for: "assignee_gid", class: "sr-only") { t("appwork_crm.tasks.form.assignee") }
        NativeSelect(id: "assignee_gid", name: "assignee_gid", title: t("appwork_crm.tasks.form.assignee")) do
          @owners.each { |owner| option(value: owner.to_gid.to_s) { Appwork::Crm.owner_label(owner) } }
        end
      end

      def subject_field
        return if @subject || @subjects.nil?

        label(for: "subject_gid", class: "sr-only") { t("appwork_crm.tasks.form.subject") }
        NativeSelect(id: "subject_gid", name: "subject_gid", title: t("appwork_crm.tasks.form.subject")) do
          option(value: "") { t("appwork_crm.tasks.form.no_subject") }
          @subjects.each do |kind, records|
            next if records.empty?

            optgroup(label: t("appwork_crm.sections.#{kind}")) do
              records.each { |record| option(value: record.to_gid.to_s) { record.to_s } }
            end
          end
        end
      end
    end
  end
end
