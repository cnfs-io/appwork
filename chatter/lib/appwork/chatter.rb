require "partitia/support"
require "partitia/ui"
require "appwork/chatter/version"
require "appwork/chatter/engine"

module Appwork
  # Direct and group conversations between the host's participants (any model that includes
  # Appwork::Chatter::Participant), delivered live over Turbo Streams when the host has
  # turbo-rails. Screens are Phlex (partitia-ui's bases, the host's RubyUI kit) and render in
  # the host's layout (ADR 0008).
  #
  # Who is talking: the request's actor, which the app sets once for every engine
  # (partitia-support's Partitia::Support.current_actor; default: the controller's
  # current_user), as it sets where a signed-out visitor signs in (.sign_in_path). The actor
  # must be a Participant. Whom one may talk to is chatter's own seam, from
  # config/initializers/appwork_chatter.rb (appwork:chatter:install writes it, commented):
  #
  #   Appwork::Chatter.participant_candidates = -> { Partitia::Iam::HumanPrincipal.order(:name).to_a }
  module Chatter
    # Screens: app/views/appwork/chatter/<resource>/<action>.rb is
    # Appwork::Chatter::Views::<Resource>::<Action> (the engine pushes that directory).
    module Views
    end

    class << self
      # Callable () -> whom a participant may start a conversation with (the engine never
      # names a host model). Default: no one.
      attr_writer :participant_candidates

      def participant_candidates = @participant_candidates || -> { [] }

      # Every seam back to its default (specs).
      def reset! = (@participant_candidates = nil)
    end
  end
end

# Named rate limits (partitia-support's RateLimit: requests per client IP, `within` seconds);
# an app overrides them in config/partitia_rate_limits.yml (limits.<name>)
Partitia::Support::RateLimit.register(:appwork_chatter_message, to: 60, within: 60)      # sending a message
Partitia::Support::RateLimit.register(:appwork_chatter_conversation, to: 20, within: 60) # starting one
