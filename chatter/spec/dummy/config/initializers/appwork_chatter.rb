# appwork-chatter configuration: who is talking (appwork-chatter's README, "Seams").
#
# chatter's controllers inherit the app's base controller, so its screens render in the app's
# layout (partitia-ui's shell) and run its filters. Default:
# Appwork::Chatter.parent_controller = "::ApplicationController"

# The participant a request acts as, given the controller (nil: signed out, Messages asks to
# sign in). Default: the controller's current_user (partitia-iam's Authenticatable).
# Appwork::Chatter.current_participant = ->(controller) { Partitia::Iam::Current.user }

# Whom a participant may start a conversation with. Default: no one.
# Appwork::Chatter.participant_candidates = -> { Person.order(:name).to_a }

# Where a signed-out visitor signs in (the link Messages shows). Default: none.
# Appwork::Chatter.sign_in_path = ->(controller) { controller.partitia_cognito.login_path }

# Each model that chats includes Appwork::Chatter::Participant (in the model, or here):
# Rails.application.config.to_prepare { Person.include Appwork::Chatter::Participant }

# The dummy: its people and agents chat (fake auth: the switcher in the layout picks who you
# are; current_participant is the default, the host's current_user)
Appwork::Chatter.participant_candidates = -> { Person.order(:name).to_a + Agent.order(:name).to_a }
