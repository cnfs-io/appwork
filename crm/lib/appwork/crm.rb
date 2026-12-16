require "partitia/support"
require "partitia/ui"
require "appwork/crm/version"
require "appwork/crm/config"
require "appwork/crm/engine"

# appwork's engines are a family: Appwork::Crm logs and instruments as appwork_crm
Partitia::Support.component_namespaces << "Appwork"

module Appwork
  # A light CRM: leads qualified and converted into contacts (and their companies) and deals,
  # deals moved through the app's pipeline of stages (Stage), and the activity (notes, calls,
  # emails, meetings) on any of them. Company-based or individual-based (Appwork::Crm::Config.mode).
  # Screens are Phlex (partitia-ui's bases, the host's RubyUI kit) and render in the host's
  # layout (ADR 0008).
  #
  # The host wires who is working from config/initializers/appwork_crm.rb
  # (appwork:crm:install writes it, commented):
  #
  #   Appwork::Crm.current_owner = ->(controller) { Partitia::Iam::Current.user }
  #   Appwork::Crm.owner_candidates = -> { Partitia::Iam::HumanPrincipal.order(:name).to_a }
  module Crm
    # Screens: app/views/appwork/crm/<resource>/<action>.rb is
    # Appwork::Crm::Views::<Resource>::<Action> (the engine pushes that directory).
    module Views
    end

    # The user a request acts as: the host's current user, by default (a controller that
    # defines current_user, as partitia-iam's Authenticatable does).
    DEFAULT_CURRENT_OWNER = lambda do |controller|
      controller.send(:current_user) if controller.respond_to?(:current_user, true)
    end

    # partitia-tenanted's after_provision hook (the engine registers it when the app is
    # tenanted): the new tenant's default pipeline. context is the Tenant, or the platform's
    # PlatformContext, which is skipped.
    SEED_TENANT_PIPELINE = lambda do |context|
      next if defined?(Partitia::Tenanted::PlatformContext) && context.is_a?(Partitia::Tenanted::PlatformContext)

      Appwork::Crm::Stage.seed_defaults!
    end

    # The host's base controller (a string, constantized when crm's controllers load): crm's
    # screens render in its layout and run its filters.
    mattr_accessor :parent_controller, default: "::ApplicationController"

    class << self
      # Callable (controller) -> the acting user (owner of what they create), or nil (signed out).
      attr_writer :current_owner

      # Callable () -> whom a record may be assigned to. Default: no one (the creator owns it).
      attr_writer :owner_candidates

      # Callable (controller) -> where a signed-out visitor signs in, or nil (no link).
      attr_accessor :sign_in_path

      def current_owner = @current_owner || DEFAULT_CURRENT_OWNER

      def owner_candidates = @owner_candidates || -> { [] }

      def config = Config.instance

      def companies? = config.companies?

      # The acting user for a controller or a view (the navigation item's visible_if gets the
      # view), nil when there is none.
      def owner_for(controller_or_view)
        controller = controller_or_view.respond_to?(:controller) ? controller_or_view.controller : controller_or_view
        current_owner.call(controller)
      end

      # What crm shows for an owner (any host model): its name, else email, else to_s.
      def owner_label(owner)
        return if owner.nil?

        %i[crm_display_name name email].each { |m| return owner.public_send(m) if owner.respond_to?(m) }
        owner.to_s
      end

      # Every seam back to its default, and the config re-read (specs).
      def reset!
        @current_owner = @owner_candidates = @sign_in_path = nil
        self.parent_controller = "::ApplicationController"
        Config.reset_instance!
      end
    end
  end
end

# Named rate limits (partitia-support's RateLimit: requests per client IP, `within` seconds);
# an app overrides them in config/partitia_rate_limits.yml (limits.<name>)
Partitia::Support::RateLimit.register(:appwork_crm_create, to: 60, within: 60)  # each create
Partitia::Support::RateLimit.register(:appwork_crm_search, to: 120, within: 60) # the search box
Partitia::Support::RateLimit.register(:appwork_crm_convert, to: 30, within: 60) # converting a lead
