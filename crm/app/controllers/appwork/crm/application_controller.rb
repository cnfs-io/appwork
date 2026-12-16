module Appwork
  module Crm
    # Inherits the host's base controller (Appwork::Crm.parent_controller, default
    # ::ApplicationController): crm's screens render in the host's layout (partitia-ui's shell,
    # in an app cnfs new made) and run the host's filters, sign-in resolution included.
    class ApplicationController < Appwork::Crm.parent_controller.constantize
      before_action :require_owner
      before_action { Current.actor = current_owner }

      helper_method :current_owner

      private

      # The acting user, from the host (Appwork::Crm.current_owner)
      def current_owner
        return @current_owner if defined?(@current_owner)

        @current_owner = Appwork::Crm.current_owner.call(self)
      end

      def require_owner
        return if current_owner

        render Views::Owners::Missing.new(sign_in_path: Appwork::Crm.sign_in_path&.call(self)), status: :unauthorized
      end

      # Companies exist only in company mode: 404 in individual mode
      def require_companies
        head :not_found unless Appwork::Crm.companies?
      end

      # Whom a record may be assigned to: the host's candidates, the acting user among them
      def owner_options
        candidates = Array(Appwork::Crm.owner_candidates.call)
        candidates.include?(current_owner) ? candidates : [ current_owner, *candidates ]
      end

      # A list's filters and sort (Lists::*, partitia-ui's list base) from the query string:
      # "mine" is the acting user; the owner filter offers the host's other candidates
      def list_for(klass, relation)
        klass.new(relation, params, user: current_owner, owners: owner_options - [ current_owner ],
                                    owner_label: Appwork::Crm.method(:owner_label))
      end

      # Whom a task may be for: owner_options, the acting user first
      def assignee_options = [ current_owner, *(owner_options - [ current_owner ]) ]

      # A record's open tasks, soonest first, for its tasks card
      def open_tasks(record) = record.tasks.open.by_due.includes(:assignee).to_a

      # The owner (or assignee) the form chose (a GlobalID among owner_options), else `fallback`
      def chosen_owner(fallback, param: :owner_gid)
        gid = params[param].presence
        gid && owner_options.find { |owner| owner.to_gid.to_s == gid } || fallback
      end

      def saved(record, notice_key)
        redirect_to record, notice: t("appwork_crm.flash.#{notice_key}", name: record.to_s), status: :see_other
      end
    end
  end
end
