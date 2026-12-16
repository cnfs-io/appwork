require "test_helper"

# crm's models a host may extend (support D9), and the dummy host's extension of Contact
# (test/dummy/config/initializers/extensions.rb, app/models/contact_extension.rb)
class Appwork::Crm::ExtensionPointsTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  test "is every model but Stage" do
    %w[Lead Contact Company Deal Task Activity].each do |model|
      assert_same true, "Appwork::Crm::#{model}".constantize.extension_point?, model
    end
    assert_same false, Appwork::Crm::Stage.extension_point?
  end

  test "carries the host's extension: its association both ways, scope and callback" do
    contact = create(:appwork_crm_contact, lgat_referral_source: "  web ")
    Enrollment.create!(contact: contact, program: "Basic")

    assert_includes Appwork::Crm::Contact.ancestors, ContactExtension
    assert_equal [ "Basic" ], contact.reload.enrollments.map(&:program)
    assert_predicate contact, :enrolled?
    assert_equal "web", contact.lgat_referral_source
    assert_equal [ contact ], Appwork::Crm::Contact.enrolled.to_a
    assert_same true, Partitia::Support::Extensions.verify!
  end

  test "keeps a contact the host refuses to lose" do
    contact = create(:appwork_crm_contact)
    Enrollment.create!(contact: contact, program: "Basic")

    assert_same false, contact.destroy
    assert_match(/enrollments/i, contact.errors.full_messages.to_sentence)
  end

  test "lets the host react to crm.deal.won through its job" do
    contact = create(:appwork_crm_contact)
    deal = create(:appwork_crm_deal, contact: contact, name: "Advanced course")

    perform_enqueued_jobs { deal.update!(stage: stage(:won)) }

    assert_attributes Enrollment.find_by(deal: deal), contact: contact, program: "Advanced course"
  end
end
