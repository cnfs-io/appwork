module Appwork
  module Crm
    # crm's sections as tabs (one "CRM" item in the shell's menu; these inside it). Companies
    # only in company mode; Tasks (My tasks) beside the overview; Pipeline (the stages) last.
    class SectionNav < Partitia::Ui::Component
      def initialize(current:)
        @current = current
      end

      def view_template
        nav(class: "mb-6 flex gap-1 overflow-x-auto border-b border-border", aria_label: t("appwork_crm.navigation.crm"), data: { crm: "sections" }) do
          sections.each { |key, path| tab(key, path) }
        end
      end

      private

      def sections
        items = { dashboard: appwork_crm.root_path, tasks: appwork_crm.tasks_path, leads: appwork_crm.leads_path, contacts: appwork_crm.contacts_path }
        items[:companies] = appwork_crm.companies_path if Appwork::Crm.companies?
        items.merge(deals: appwork_crm.deals_path, stages: appwork_crm.stages_path)
      end

      def tab(key, path)
        active = key == @current
        a(href: path, aria_current: (active ? "page" : nil), data: { crm_section: key },
          class: [ "-mb-px whitespace-nowrap border-b-2 px-3 py-2 text-sm font-medium transition-colors",
                   active ? "border-primary text-foreground" : "border-transparent text-muted-foreground hover:text-foreground" ]) do
          t("appwork_crm.sections.#{key}")
        end
      end
    end
  end
end
