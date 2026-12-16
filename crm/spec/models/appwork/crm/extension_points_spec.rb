require "rails_helper"

# crm's models a host may extend (support D9), and the dummy host's extension of Contact
# (spec/dummy/config/initializers/extensions.rb, app/models/contact_extension.rb)
RSpec.describe "crm extension points" do
  include ActiveJob::TestHelper

  it "is every model but Stage" do
    %w[Lead Contact Company Deal Task Activity].each do |model|
      expect("Appwork::Crm::#{model}".constantize.extension_point?).to be(true), model
    end
    expect(Appwork::Crm::Stage.extension_point?).to be(false)
  end

  it "carries the host's extension: its association both ways, scope and callback" do
    contact = create(:appwork_crm_contact, lgat_referral_source: "  web ")
    Enrollment.create!(contact: contact, program: "Basic")

    expect(Appwork::Crm::Contact.include?(ContactExtension)).to be(true)
    expect(contact.reload.enrollments.map(&:program)).to eq([ "Basic" ])
    expect(contact).to be_enrolled
    expect(contact.lgat_referral_source).to eq("web")
    expect(Appwork::Crm::Contact.enrolled).to eq([ contact ])
    expect(Partitia::Support::Extensions.verify!).to be(true)
  end

  it "keeps a contact the host refuses to lose" do
    contact = create(:appwork_crm_contact)
    Enrollment.create!(contact: contact, program: "Basic")

    expect(contact.destroy).to be(false)
    expect(contact.errors.full_messages.to_sentence).to match(/enrollments/i)
  end

  it "lets the host react to crm.deal.won through its job" do
    contact = create(:appwork_crm_contact)
    deal = create(:appwork_crm_deal, contact: contact, name: "Advanced course")

    perform_enqueued_jobs { deal.update!(stage: stage(:won)) }

    expect(Enrollment.find_by(deal: deal)).to have_attributes(contact: contact, program: "Advanced course")
  end
end
