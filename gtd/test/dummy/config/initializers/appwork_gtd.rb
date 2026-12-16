# appwork-gtd configuration (appwork-gtd's README, "Seams").
#
# Settings are Appwork::Gtd::Config: config/appwork_gtd.yml, credentials appwork_gtd, or ENV
# APPWORK_GTD_REVIEW_INTERVAL_DAYS=7, APPWORK_GTD_WAITING_STALE_DAYS=7.
#
# Whose GTD it is, where a signed-out visitor signs in and the base controller gtd's screens
# inherit are the app's, set once for every engine in config/initializers/partitia_support.rb
# (Partitia::Support.current_actor, .sign_in_path, .parent_controller; default: the
# controller's current_user, no link, ::ApplicationController). Each owner sees only their own.
#
# Only for gtd to act for someone else than the other engines (the class reloads):
# Rails.application.config.to_prepare do
#   Appwork::Gtd::ApplicationController.actor_seam = ->(controller) { Partitia::Iam::Current.user }
# end

# The dummy: the actor is the default, the host's current_user (fake auth: the switcher in the
# layout picks who you are)
