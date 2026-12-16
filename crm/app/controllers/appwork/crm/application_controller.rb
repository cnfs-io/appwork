module Appwork
  module Crm
    # Inherits the host's base controller (Appwork::Crm.parent_controller, default
    # ::ApplicationController): crm's screens render in the host's layout (partitia-ui's shell,
    # in an app cnfs new made) and run the host's filters, sign-in resolution included.
    class ApplicationController < Appwork::Crm.parent_controller.constantize
      # partitia_rate_limit <name>: the engine's named limits (lib/appwork/crm.rb)
      include Partitia::Support::RateLimiting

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

      # params[key] permitted to `attributes` when the request sends it (anything but a hash
      # there is a 400, as params.expect answers), else none
      def optional_params(key, attributes)
        params.key?(key) ? params.expect(key => attributes) : ActionController::Parameters.new.permit!
      end

      # The owner (or assignee) the form chose (a GlobalID among owner_options), else `fallback`
      def chosen_owner(fallback, param: :owner_gid)
        gid = params[param].presence
        gid && owner_options.find { |owner| owner.to_gid.to_s == gid } || fallback
      end

      # Delete a record, or say why not. A host may refuse (support D9): a restrict_with_error
      # association or a callback it added, or a foreign key from one of its tables. Gone:
      # redirect to `to` with the notice; refused: back to `back` with the reason, never a 500.
      def destroy_record(record, to:, back:, notice:)
        if destroy_or_refuse(record)
          redirect_to to, notice: notice, status: :see_other
        else
          name = record.to_s.start_with?("#<") ? record.model_name.human : record.to_s
          redirect_to back, alert: t("appwork_crm.flash.not_deleted", name: name, reason: record.errors.full_messages.to_sentence),
                            status: :see_other
        end
      end

      def destroy_or_refuse(record)
        record.destroy
      rescue ActiveRecord::InvalidForeignKey, ActiveRecord::RecordNotDestroyed
        record.errors.add(:base, t("appwork_crm.flash.in_use")) if record.errors.empty?
        false
      end

      # The fields a host added to a model's form (partitia-ui's host fields), to permit
      def host_fields(model) = Partitia::Ui::HostFields.permitted(model)

      def saved(record, notice_key)
        redirect_to record, notice: t("appwork_crm.flash.#{notice_key}", name: record.to_s), status: :see_other
      end
    end
  end
end
