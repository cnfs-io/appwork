# appwork-crm configuration: who works the CRM (appwork-crm's README, "Seams").
#
# Settings (mode, currency) are Appwork::Crm::Config: config/appwork_crm.yml, credentials
# appwork_crm, or ENV APPWORK_CRM_MODE=company|individual, APPWORK_CRM_CURRENCY=USD.
#
# crm's controllers inherit the app's base controller, so its screens render in the app's
# layout (partitia-ui's shell) and run its filters. Default:
# Appwork::Crm.parent_controller = "::ApplicationController"

# The user a request acts as, given the controller (nil: signed out, the CRM asks to sign
# in); it owns what it creates and authors activity. Default: the controller's current_user.
# Appwork::Crm.current_owner = ->(controller) { Partitia::Iam::Current.user }

# Whom a lead, contact, company or deal may be assigned to. Default: no one (the creator owns it).
# Appwork::Crm.owner_candidates = -> { User.order(:name).to_a }

# Where a signed-out visitor signs in (the link the CRM shows). Default: none.
# Appwork::Crm.sign_in_path = ->(controller) { controller.partitia_cognito.login_path }

# The dummy: its people own records (fake auth: the switcher in the layout picks who you are;
# current_owner is the default, the host's current_user)
Appwork::Crm.owner_candidates = -> { Person.order(:name).to_a }
