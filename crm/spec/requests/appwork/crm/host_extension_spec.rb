require "rails_helper"

# crm under a host that extends it (support D9): the dummy's enrollments refuse deletes, and
# its referral source column shows on the contact's screens (partitia-ui's host fields)
RSpec.describe "Appwork::Crm under a host's extension", type: :request do
  let(:yann) { create(:person, name: "Yann") }
  let(:contact) { create(:appwork_crm_contact, first_name: "Priya", last_name: "Raman", lgat_referral_source: "Guest event") }

  def page = Nokogiri::HTML(response.body)

  before { sign_in yann }

  describe "a refused delete" do
    it "flashes the reason and keeps the contact (restrict_with_error), not a 500" do
      Enrollment.create!(contact: contact, program: "Basic")

      delete "/crm/contacts/#{contact.id}"

      expect(response).to redirect_to("/crm/contacts/#{contact.id}")
      expect(response).to have_http_status(:see_other)
      expect(flash[:alert]).to match(/Priya Raman wasn.t deleted: .*enrollments/i)
      expect(Appwork::Crm::Contact.exists?(contact.id)).to be(true)
      follow_redirect!
      expect(page.at("#alert").text).to include("wasn't deleted")
    end

    it "flashes that it is in use when a host table's foreign key refuses (a deal)" do
      deal = create(:appwork_crm_deal, contact: contact, name: "Basic course")
      Enrollment.create!(contact: contact, deal: deal, program: "Basic")

      delete "/crm/deals/#{deal.id}"

      expect(response).to redirect_to("/crm/deals/#{deal.id}")
      expect(flash[:alert]).to eq("Basic course wasn't deleted: other records still refer to it")
      expect(Appwork::Crm::Deal.exists?(deal.id)).to be(true)
    end

    it "deletes when nothing refuses" do
      delete "/crm/contacts/#{contact.id}"

      expect(response).to redirect_to("/crm/contacts")
      expect(flash[:notice]).to eq("Priya Raman deleted.")
    end
  end

  describe "host fields" do
    it "shows them on the contact's page, labelled by the host" do
      Enrollment.create!(contact: contact, program: "Basic")

      get "/crm/contacts/#{contact.id}"

      details = page.css("dl div").to_h { |row| [ row.at("dt").text, row.at("dd").text ] }
      expect(details).to include("Referral source" => "Guest event", "Enrolled" => "Yes")
    end

    it "draws them in the contact's form and saves them" do
      get "/crm/contacts/#{contact.id}/edit"

      expect(page.at("[data-crm=host_fields] input#contact_lgat_referral_source")["value"]).to eq("Guest event")
      expect(page.at("label[for=contact_lgat_referral_source]").text).to eq("Referral source")

      patch "/crm/contacts/#{contact.id}", params: { contact: { lgat_referral_source: "Referral" } }

      expect(contact.reload.lgat_referral_source).to eq("Referral")
    end

    it "leaves a model without host fields as it was" do
      get "/crm/leads/new"

      expect(page.at("[data-crm=host_fields]")).to be_nil
    end
  end
end
