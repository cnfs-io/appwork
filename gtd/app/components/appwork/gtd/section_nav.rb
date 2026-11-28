module Appwork
  module Gtd
    # gtd's lists as tabs (one "GTD" item in the shell's menu; these inside it), the inbox
    # with its count
    class SectionNav < Partitia::Ui::Component
      def initialize(current:, inbox_count: nil)
        @current = current
        @inbox_count = inbox_count
      end

      def view_template
        nav(class: "mb-6 flex gap-1 overflow-x-auto border-b border-border", aria_label: t("appwork_gtd.navigation.gtd"), data: { gtd: "sections" }) do
          sections.each { |key, path| tab(key, path) }
        end
      end

      private

      def sections
        {
          inbox: appwork_gtd.inbox_path, next: appwork_gtd.next_actions_path, waiting: appwork_gtd.waiting_path,
          someday: appwork_gtd.someday_path, projects: appwork_gtd.projects_path, review: appwork_gtd.review_path,
          done: appwork_gtd.done_path
        }
      end

      def tab(key, path)
        active = key == @current
        a(href: path, aria_current: (active ? "page" : nil), data: { gtd_section: key.to_s },
          class: [ "-mb-px inline-flex items-center gap-2 whitespace-nowrap border-b-2 px-3 py-2 text-sm font-medium transition-colors",
                   active ? "border-primary text-foreground" : "border-transparent text-muted-foreground hover:text-foreground" ]) do
          plain t("appwork_gtd.sections.#{key}")
          Badge(variant: :primary, size: :sm, data: { gtd: "inbox-count" }) { @inbox_count.to_s } if key == :inbox && @inbox_count.to_i.positive?
        end
      end
    end
  end
end
