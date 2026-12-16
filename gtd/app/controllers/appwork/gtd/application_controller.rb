module Appwork
  module Gtd
    # Inherits the app's base controller (Partitia::Support.parent_controller, default
    # ::ApplicationController): gtd's screens render in the app's layout (partitia-ui's shell,
    # in an app cnfs new made) and run its filters, sign-in resolution included. Whose GTD it
    # is: the request's actor (Partitia::Support::ActsForPrincipal), else the sign-in card.
    class ApplicationController < Partitia::Support.parent_controller.constantize
      include Partitia::Support::ActsForPrincipal
      # partitia_rate_limit <name>: the engine's named limits (lib/appwork/gtd.rb)
      include Partitia::Support::RateLimiting

      before_action :require_principal

      helper_method :current_owner

      private

      # The owner of what the request captures and sees: the actor
      def current_owner = current_actor

      def sign_in_page_title = t("appwork_gtd.navigation.gtd")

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
