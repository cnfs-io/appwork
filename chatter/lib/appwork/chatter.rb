require "partitia/support"
require "partitia/ui"
require "appwork/chatter/version"
require "appwork/chatter/engine"

# appwork's engines are a family: Appwork::Crm logs and instruments as appwork_crm
Partitia::Support.component_namespaces << "Appwork"

module Appwork
  # Direct and group conversations between the host's participants (any model that includes
  # Appwork::Chatter::Participant), delivered live over Turbo Streams when the host has
  # turbo-rails. Screens are Phlex (partitia-ui's bases, the host's RubyUI kit) and render in
  # the host's layout (ADR 0008).
  #
  # The host wires who is talking through the seams below, from
  # config/initializers/appwork_chatter.rb (appwork:chatter:install writes it, commented). In
  # an app cnfs new made with partitia-iam, cnfs wires them to the signed-in principal:
  #
  #   Appwork::Chatter.current_participant    = ->(controller) { Partitia::Iam::Current.user }
  #   Appwork::Chatter.participant_candidates = -> { Partitia::Iam::HumanPrincipal.order(:name).to_a }
  #   Appwork::Chatter.sign_in_path           = ->(controller) { controller.partitia_cognito.login_path }
  module Chatter
    # Screens: app/views/appwork/chatter/<resource>/<action>.rb is
    # Appwork::Chatter::Views::<Resource>::<Action> (the engine pushes that directory).
    module Views
    end

    # The participant the request acts as: the host's current user, by default (a controller
    # that defines current_user, as partitia-iam's Authenticatable does).
    DEFAULT_CURRENT_PARTICIPANT = lambda do |controller|
      controller.send(:current_user) if controller.respond_to?(:current_user, true)
    end

    # The host's base controller (a string, constantized when chatter's controllers load):
    # chatter's screens render in its layout and run its filters.
    mattr_accessor :parent_controller, default: "::ApplicationController"

    class << self
      # Callable (controller) -> the acting participant, or nil (signed out).
      attr_writer :current_participant

      # Callable () -> whom a participant may start a conversation with (the engine never
      # names a host model). Default: no one.
      attr_writer :participant_candidates

      # Callable (controller) -> where a signed-out visitor signs in, or nil (no link).
      attr_accessor :sign_in_path

      def current_participant = @current_participant || DEFAULT_CURRENT_PARTICIPANT

      def participant_candidates = @participant_candidates || -> { [] }

      # The acting participant for a controller or a view (the navigation item's visible_if
      # gets the view), nil when there is none or the seam fails to say.
      def participant_for(controller_or_view)
        controller = controller_or_view.respond_to?(:controller) ? controller_or_view.controller : controller_or_view
        current_participant.call(controller)
      end

      # Every seam back to its default (specs).
      def reset!
        @current_participant = @participant_candidates = @sign_in_path = nil
        self.parent_controller = "::ApplicationController"
      end
    end
  end
end

# Named rate limits (partitia-support's RateLimit: requests per client IP, `within` seconds);
# an app overrides them in config/partitia_rate_limits.yml (limits.<name>)
Partitia::Support::RateLimit.register(:appwork_chatter_message, to: 60, within: 60)      # sending a message
Partitia::Support::RateLimit.register(:appwork_chatter_conversation, to: 20, within: 60) # starting one
