# What this host adds to crm (support D9): one module per model, by name; the fields crm's
# screens show; nothing else reopens an engine class.
Partitia::Support.extend_model "Appwork::Crm::Contact", with: "ContactExtension"

Partitia::Ui.host_fields "Appwork::Crm::Contact",
  show: [ :lgat_referral_source, { enrolled: ->(contact) { contact.enrolled? ? I18n.t(:yes) : I18n.t(:no) } } ],
  form: [ :lgat_referral_source ]

# Reactions to crm's events (Rails.event) are jobs
Partitia::Support.on_event "crm.deal.won", job: "EnrollFromDealJob"
