# appwork-chatter configuration: who is talking (appwork-chatter's README, "Seams").
#
# Who is talking (the request's actor, a Participant), where a signed-out visitor signs in and
# the base controller chatter's screens inherit are the app's, set once for every engine in
# config/initializers/partitia_support.rb (Partitia::Support.current_actor, .sign_in_path,
# .parent_controller; default: the controller's current_user, no link, ::ApplicationController).
#
# Only for chatter to act for someone else than the other engines (the class reloads):
# Rails.application.config.to_prepare do
#   Appwork::Chatter::ApplicationController.actor_seam = ->(controller) { Partitia::Iam::Current.user }
# end

# Whom a participant may start a conversation with. Default: no one.
# Appwork::Chatter.participant_candidates = -> { Person.order(:name).to_a }

# Each model that chats includes Appwork::Chatter::Participant (in the model, or here):
# Rails.application.config.to_prepare { Person.include Appwork::Chatter::Participant }

# The dummy: its people and agents chat (fake auth: the switcher in the layout picks who you
# are; the actor is the default, the host's current_user)
Appwork::Chatter.participant_candidates = -> { Person.order(:name).to_a + Agent.order(:name).to_a }
