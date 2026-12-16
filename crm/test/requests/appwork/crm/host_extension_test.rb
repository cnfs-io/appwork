require "test_helper"

# crm under a host that extends it (support D9): the dummy's enrollments refuse deletes, and
# its referral source column shows on the contact's screens (partitia-ui's host fields)
class Appwork::Crm::HostExtensionTest < ActionDispatch::IntegrationTest
  setup do
    sign_in create(:person, name: "Yann")
    @contact = create(:appwork_crm_contact, first_name: "Priya", last_name: "Raman", lgat_referral_source: "Guest event")
  end

  test "a refused delete flashes the reason and keeps the contact (restrict_with_error), not a 500" do
    Enrollment.create!(contact: @contact, program: "Basic")

    delete "/crm/contacts/#{@contact.id}"

    assert_redirected_to "/crm/contacts/#{@contact.id}"
    assert_response :see_other
    assert_match(/Priya Raman wasn.t deleted: .*enrollments/i, flash[:alert])
    assert Appwork::Crm::Contact.exists?(@contact.id)
    follow_redirect!

    assert_includes page.at("#alert").text, "wasn't deleted"
  end

  test "a refused delete flashes that it is in use when a host table's foreign key refuses (a deal)" do
    deal = create(:appwork_crm_deal, contact: @contact, name: "Basic course")
    Enrollment.create!(contact: @contact, deal: deal, program: "Basic")

    delete "/crm/deals/#{deal.id}"

    assert_redirected_to "/crm/deals/#{deal.id}"
    assert_equal "Basic course wasn't deleted: other records still refer to it", flash[:alert]
    assert Appwork::Crm::Deal.exists?(deal.id)
  end

  test "deletes when nothing refuses" do
    delete "/crm/contacts/#{@contact.id}"

    assert_redirected_to "/crm/contacts"
    assert_equal "Priya Raman deleted.", flash[:notice]
  end

  test "host fields show on the contact's page, labelled by the host" do
    Enrollment.create!(contact: @contact, program: "Basic")

    get "/crm/contacts/#{@contact.id}"

    details = page.css("dl div").to_h { |row| [ row.at("dt").text, row.at("dd").text ] }

    assert_equal({ "Referral source" => "Guest event", "Enrolled" => "Yes" }, details.slice("Referral source", "Enrolled"))
  end

  test "host fields are drawn in the contact's form and saved" do
    get "/crm/contacts/#{@contact.id}/edit"

    assert_equal "Guest event", page.at("[data-crm=host_fields] input#contact_lgat_referral_source")["value"]
    assert_equal "Referral source", page.at("label[for=contact_lgat_referral_source]").text

    patch "/crm/contacts/#{@contact.id}", params: { contact: { lgat_referral_source: "Referral" } }

    assert_equal "Referral", @contact.reload.lgat_referral_source
  end

  test "a model without host fields is left as it was" do
    get "/crm/leads/new"

    assert_nil page.at("[data-crm=host_fields]")
  end
end
