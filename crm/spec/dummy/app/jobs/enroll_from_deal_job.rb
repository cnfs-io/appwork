# A host's reaction to crm.deal.won (config/initializers/extensions.rb): the deal's contact
# is enrolled. Durable work goes in a job; the event only enqueues it.
class EnrollFromDealJob < ApplicationJob
  def perform(id:, **)
    deal = Appwork::Crm::Deal.find(id)
    return unless deal.contact

    Enrollment.find_or_create_by!(deal: deal) { |enrollment| enrollment.assign_attributes(contact: deal.contact, program: deal.name) }
  end
end
