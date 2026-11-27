require "rails_helper"

RSpec.describe "Appwork::Crm records", type: :request do
  let(:ada) { create(:person, name: "Ada") }
  let(:grace) { create(:person, name: "Grace") }

  def page = Nokogiri::HTML(response.body)

  before { sign_in ada }

  it "creates a lead owned by the signed-in user, 303 to it" do
    post "/crm/leads", params: { lead: { first_name: "Marge", email: "marge@example.com", source: "referral" } }

    lead = Appwork::Crm::Lead.last
    expect(response).to redirect_to("/crm/leads/#{lead.id}")
    expect(response).to have_http_status(:see_other)
    expect(lead).to have_attributes(first_name: "Marge", owner: ada, status: "open")
  end

  it "assigns a record to another candidate owner" do
    post "/crm/companies", params: { company: { name: "Acme" }, owner_gid: grace.to_gid.to_s }

    expect(Appwork::Crm::Company.last.owner).to eq(grace)
  end

  it "ignores an owner who is not a candidate" do
    stranger = Appwork::Crm::Company.create!(name: "Not a person")
    post "/crm/companies", params: { company: { name: "Acme" }, owner_gid: stranger.to_gid.to_s }

    expect(Appwork::Crm::Company.last.owner).to eq(ada)
  end

  it "answers 422 with the errors for an invalid record" do
    post "/crm/contacts", params: { contact: { first_name: "", email: "nope" } }

    expect(response).to have_http_status(:unprocessable_content)
    expect(page.at("#form_errors").text).to include("First name can't be blank", "Email is invalid")
    expect(page.at("#contact_first_name")["aria-invalid"]).to eq("true")
  end

  it "updates and deletes a deal" do
    deal = create(:appwork_crm_deal, name: "Old")

    patch "/crm/deals/#{deal.id}", params: { deal: { name: "New", amount: "250" } }
    expect(deal.reload).to have_attributes(name: "New", amount: 250)

    delete "/crm/deals/#{deal.id}"
    expect(response).to redirect_to("/crm/deals")
    expect(Appwork::Crm::Deal.exists?(deal.id)).to be(false)
  end

  it "moves a deal to another stage" do
    deal = create(:appwork_crm_deal, stage: :proposal)

    patch "/crm/deals/#{deal.id}/stage", params: { stage: "won" }

    expect(deal.reload).to be_won
    follow_redirect!
    expect(page.text).to include("Moved to Won.")
  end

  it "converts a lead into a contact, company and deal, landing on the deal" do
    lead = create(:appwork_crm_lead, first_name: "Ellen", company_name: "Weyland-Yutani")

    post "/crm/leads/#{lead.id}/convert", params: { deal: { name: "Terraforming", amount: "5000" } }

    deal = Appwork::Crm::Deal.last
    expect(response).to redirect_to("/crm/deals/#{deal.id}")
    expect(deal.company.name).to eq("Weyland-Yutani")
    expect(lead.reload).to be_converted
  end

  it "says why a lead cannot be converted" do
    lead = create(:appwork_crm_lead, status: :disqualified)

    post "/crm/leads/#{lead.id}/convert"

    follow_redirect!
    expect(page.at("#alert").text).to include("Only a lead that is neither converted nor disqualified")
  end

  it "keeps company_id out of a contact in individual mode" do
    company = create(:appwork_crm_company)
    with_mode("individual") do
      post "/crm/contacts", params: { contact: { first_name: "Sam", company_id: company.id } }
    end

    expect(Appwork::Crm::Contact.last.company).to be_nil
  end

  describe "activity" do
    it "logs activity on a record, authored by the signed-in user, back on its screen" do
      contact = create(:appwork_crm_contact)

      post "/crm/activities", params: { activity: { subject_type: "Appwork::Crm::Contact", subject_id: contact.id, kind: "call", body: "Left a voicemail" } }

      expect(response).to redirect_to("/crm/contacts/#{contact.id}")
      expect(contact.activities.last).to have_attributes(kind: "call", body: "Left a voicemail", author: ada)
      follow_redirect!
      expect(page.at("[data-crm=activities]").text).to include("Left a voicemail", "Ada")
    end

    it "refuses a subject that is not crm's" do
      post "/crm/activities", params: { activity: { subject_type: "Person", subject_id: ada.id, body: "x" } }

      expect(response).to have_http_status(:not_found)
    end
  end
end
