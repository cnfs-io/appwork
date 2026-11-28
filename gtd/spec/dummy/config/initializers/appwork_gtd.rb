# appwork-gtd configuration: whose GTD it is (appwork-gtd's README, "Seams").
#
# Settings are Appwork::Gtd::Config: config/appwork_gtd.yml, credentials appwork_gtd, or ENV
# APPWORK_GTD_REVIEW_INTERVAL_DAYS=7, APPWORK_GTD_WAITING_STALE_DAYS=7.
#
# gtd's controllers inherit the app's base controller, so its screens render in the app's
# layout (partitia-ui's shell) and run its filters. Default:
# Appwork::Gtd.parent_controller = "::ApplicationController"

# The user a request acts as, given the controller (nil: signed out, GTD asks to sign in); it
# owns everything it captures and sees only its own. Default: the controller's current_user.
# Appwork::Gtd.current_owner = ->(controller) { Partitia::Iam::Current.user }

# Where a signed-out visitor signs in (the link GTD shows). Default: none.
# Appwork::Gtd.sign_in_path = ->(controller) { controller.partitia_cognito.login_path }

# The dummy: current_owner is the default, the host's current_user (fake auth: the switcher in
# the layout picks who you are)
