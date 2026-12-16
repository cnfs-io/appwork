require "partitia/support"
require "partitia/ui"
require "appwork/gtd/version"
require "appwork/gtd/config"
require "appwork/gtd/engine"

# appwork's engines are a family: Appwork::Crm logs and instruments as appwork_crm
Partitia::Support.component_namespaces << "Appwork"

module Appwork
  # Getting Things Done: capture into the inbox, clarify each item (a next action, waiting
  # for, someday, done in two minutes, a project, or trash), next actions by context,
  # projects that need a next action, and the weekly review. Every record belongs to its
  # owner, and each owner sees only their own. Screens are Phlex (partitia-ui's bases, the
  # host's RubyUI kit) and render in the host's layout (ADR 0008).
  #
  # The host wires who is working from config/initializers/appwork_gtd.rb
  # (appwork:gtd:install writes it, commented):
  #
  #   Appwork::Gtd.current_owner = ->(controller) { Partitia::Iam::Current.user }
  module Gtd
    # Screens: app/views/appwork/gtd/<resource>/<action>.rb is
    # Appwork::Gtd::Views::<Resource>::<Action> (the engine pushes that directory).
    module Views
    end

    # The user a request acts as: the host's current user, by default (a controller that
    # defines current_user, as partitia-iam's Authenticatable does).
    DEFAULT_CURRENT_OWNER = lambda do |controller|
      controller.send(:current_user) if controller.respond_to?(:current_user, true)
    end

    # The host's base controller (a string, constantized when gtd's controllers load): gtd's
    # screens render in its layout and run its filters.
    mattr_accessor :parent_controller, default: "::ApplicationController"

    class << self
      # Callable (controller) -> the acting user (whose GTD it is), or nil (signed out).
      attr_writer :current_owner

      # Callable (controller) -> where a signed-out visitor signs in, or nil (no link).
      attr_accessor :sign_in_path

      def current_owner = @current_owner || DEFAULT_CURRENT_OWNER

      def config = Config.instance

      # The acting user for a controller or a view (the navigation item's visible_if gets the
      # view), nil when there is none.
      def owner_for(controller_or_view)
        controller = controller_or_view.respond_to?(:controller) ? controller_or_view.controller : controller_or_view
        current_owner.call(controller)
      end

      # Every seam back to its default, and the config re-read (specs).
      def reset!
        @current_owner = @sign_in_path = nil
        self.parent_controller = "::ApplicationController"
        Config.reset_instance!
      end
    end
  end
end

# Named rate limits (partitia-support's RateLimit: requests per client IP, `within` seconds);
# an app overrides them in config/partitia_rate_limits.yml (limits.<name>)
Partitia::Support::RateLimit.register(:appwork_gtd_capture, to: 60, within: 60) # capturing into the inbox
