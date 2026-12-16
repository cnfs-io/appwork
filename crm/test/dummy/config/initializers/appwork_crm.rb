# appwork-crm configuration: who works the CRM (appwork-crm's README, "Seams").
#
# Settings (mode, currency, lead sources) are Appwork::Crm::Config: config/appwork_crm.yml,
# credentials appwork_crm, or ENV APPWORK_CRM_MODE=company|individual, APPWORK_CRM_CURRENCY=USD,
# APPWORK_CRM_SOURCES=website,referral,event.
#
# Who works the CRM (the request's actor: it owns what it creates and authors activity), where
# a signed-out visitor signs in and the base controller crm's screens inherit are the app's,
# set once for every engine in config/initializers/partitia_support.rb
# (Partitia::Support.current_actor, .sign_in_path, .parent_controller; default: the
# controller's current_user, no link, ::ApplicationController).
#
# Only for crm to act for someone else than the other engines (the class reloads):
# Rails.application.config.to_prepare do
#   Appwork::Crm::ApplicationController.actor_seam = ->(controller) { Partitia::Iam::Current.user }
# end

# Whom a lead, contact, company or deal may be assigned to. Default: no one (the creator owns it).
# Appwork::Crm.owner_candidates = -> { User.order(:name).to_a }

# The dummy: its people own records (fake auth: the switcher in the layout picks who you are;
# the actor is the default, the host's current_user)
Appwork::Crm.owner_candidates = -> { Person.order(:name).to_a }
