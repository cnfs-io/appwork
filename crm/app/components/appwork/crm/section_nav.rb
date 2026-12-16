module Appwork
  module Crm
    # crm's sections as tabs (one "CRM" item in the shell's menu; these inside it). Companies
    # only in company mode; Tasks (My tasks) beside the overview; Pipeline (the stages) last.
    # The search box (across leads, contacts, companies and deals) on the right.
    class SectionNav < Partitia::Ui::Component
      # q: the search screen's term, kept in the box
      def initialize(current:, q: nil)
        @current = current
        @q = q
      end

      def view_template
        div(class: "mb-6 flex flex-wrap items-end justify-between gap-x-4 gap-y-2 border-b border-border") do
          nav(class: "flex gap-1 overflow-x-auto", aria_label: t("appwork_crm.navigation.crm"), data: { crm: "sections" }) do
            sections.each { |key, path| tab(key, path) }
          end
          search_box
        end
      end

      private

      def search_box
        form(action: appwork_crm.search_path, method: "get", role: "search", class: "mb-2 flex items-center gap-2", data: { crm: "search" }) do
          label(for: "crm_search", class: "sr-only") { t("appwork_crm.search.label") }
          Input(type: :search, id: "crm_search", name: "q", value: @q, placeholder: t("appwork_crm.search.placeholder"), class: "h-8 w-48")
          Button(type: :submit, variant: :outline, size: :sm) { t("appwork_crm.search.submit") }
        end
      end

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
