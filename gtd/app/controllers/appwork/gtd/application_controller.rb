module Appwork
  module Gtd
    # Inherits the host's base controller (Appwork::Gtd.parent_controller, default
    # ::ApplicationController): gtd's screens render in the host's layout (partitia-ui's shell,
    # in an app cnfs new made) and run the host's filters, sign-in resolution included.
    class ApplicationController < Appwork::Gtd.parent_controller.constantize
      # partitia_rate_limit <name>: the engine's named limits (lib/appwork/gtd.rb)
      include Partitia::Support::RateLimiting

      before_action :require_owner

      helper_method :current_owner

      private

      # The acting user, from the host (Appwork::Gtd.current_owner)
      def current_owner
        return @current_owner if defined?(@current_owner)

        @current_owner = Appwork::Gtd.current_owner.call(self)
      end

      def require_owner
        return if current_owner

        render Views::Owners::Missing.new(sign_in_path: Appwork::Gtd.sign_in_path&.call(self)), status: :unauthorized
      end

      # The acting user's records only: another owner's are not found (404)
      def owned(model) = model.owned_by(current_owner)

      def inbox_count = owned(Action).in_status(:inbox).count

      def contexts = owned(Context).ordered.to_a

      def active_projects = owned(Project).active.ordered.to_a

      # Delete a record, or say why not. A host may refuse (support D9): a restrict_with_error
      # association or a callback it added, or a foreign key from one of its tables. Refused:
      # back with the reason as an alert, never a 500. Returns whether it was deleted.
      def destroy_or_refuse(record, back:, title:)
        return true if record.destroy

        refused(record, back, title)
      rescue ActiveRecord::InvalidForeignKey, ActiveRecord::RecordNotDestroyed
        record.errors.add(:base, t("appwork_gtd.flash.in_use")) if record.errors.empty?
        refused(record, back, title)
      end

      def refused(record, back, title)
        redirect_to back, alert: t("appwork_gtd.flash.not_deleted", title: title, reason: record.errors.full_messages.to_sentence),
                          status: :see_other
        false
      end

      # Back where the form came from (a list), else `fallback`
      def back_to(fallback, **flash)
        redirect_back_or_to fallback, status: :see_other, **flash
      end
    end
  end
end
