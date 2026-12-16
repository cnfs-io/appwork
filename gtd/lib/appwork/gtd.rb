require "partitia/support"
require "partitia/ui"
require "appwork/gtd/version"
require "appwork/gtd/config"
require "appwork/gtd/engine"

module Appwork
  # Getting Things Done: capture into the inbox, clarify each item (a next action, waiting
  # for, someday, done in two minutes, a project, or trash), next actions by context,
  # projects that need a next action, and the weekly review. Every record belongs to its
  # owner, and each owner sees only their own. Screens are Phlex (partitia-ui's bases, the
  # host's RubyUI kit) and render in the host's layout (ADR 0008).
  #
  # Whose GTD it is: the request's actor, which the app sets once for every engine
  # (partitia-support's Partitia::Support.current_actor; default: the controller's
  # current_user), as it sets where a signed-out visitor signs in (.sign_in_path).
  module Gtd
    # Screens: app/views/appwork/gtd/<resource>/<action>.rb is
    # Appwork::Gtd::Views::<Resource>::<Action> (the engine pushes that directory).
    module Views
    end

    class << self
      def config = Config.instance

      # The config re-read (specs)
      def reset! = Config.reset_instance!
    end
  end
end

# Named rate limits (partitia-support's RateLimit: requests per client IP, `within` seconds);
# an app overrides them in config/partitia_rate_limits.yml (limits.<name>)
Partitia::Support::RateLimit.register(:appwork_gtd_capture, to: 60, within: 60) # capturing into the inbox
