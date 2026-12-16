require "rails_helper"

RSpec.describe "Appwork::Crm records", type: :request do
  let(:yann) { create(:person, name: "Yann") }
  let(:zaki) { create(:person, name: "Zaki") }

  def page = Nokogiri::HTML(response.body)

  before { sign_in yann }

  it "creates a lead owned by the signed-in user, 303 to it" do
    post "/crm/leads", params: { lead: { first_name: "Priya", email: "priya@example.com", source: "referral" } }

    lead = Appwork::Crm::Lead.last
    expect(response).to redirect_to("/crm/leads/#{lead.id}")
    expect(response).to have_http_status(:see_other)
    expect(lead).to have_attributes(first_name: "Priya", owner: yann, status: "open")
  end

  it "assigns a record to another candidate owner" do
    post "/crm/companies", params: { company: { name: "Harbourview Logistics" }, owner_gid: zaki.to_gid.to_s }

    expect(Appwork::Crm::Company.last.owner).to eq(zaki)
  end

  it "ignores an owner who is not a candidate" do
    stranger = Appwork::Crm::Company.create!(name: "Not a person")
    post "/crm/companies", params: { company: { name: "Harbourview Logistics" }, owner_gid: stranger.to_gid.to_s }

    expect(Appwork::Crm::Company.last.owner).to eq(yann)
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
    deal = create(:appwork_crm_deal, stage: stage(:proposal))

    patch "/crm/deals/#{deal.id}/stage", params: { stage_id: stage(:won).id }

    expect(deal.reload).to be_won
    expect(deal.closed_at).to be_present
    follow_redirect!
    expect(page.text).to include("Moved #{deal.name} to Won.")
    expect(page.at("#stages [aria-current=step]").text).to include("Won")
  end

  it "says why a deal cannot move to a stage that is not there" do
    deal = create(:appwork_crm_deal)

    patch "/crm/deals/#{deal.id}/stage", params: { stage_id: 0 }

    expect(deal.reload.stage).to eq(stage(:qualification))
    follow_redirect!
    expect(page.at("#alert").text).to include("Stage must exist")
  end

  it "creates a deal at the stage the form chose, else the first open one" do
    post "/crm/deals", params: { deal: { name: "Picked", stage_id: stage(:negotiation).id } }
    post "/crm/deals", params: { deal: { name: "Default" } }

    expect(Appwork::Crm::Deal.find_by!(name: "Picked").stage).to eq(stage(:negotiation))
    expect(Appwork::Crm::Deal.find_by!(name: "Default").stage).to eq(stage(:qualification))
  end

  describe "the pipeline" do
    it "adds a stage at the end, and answers 422 without a name" do
      post "/crm/pipeline", params: { stage: { name: "Churned", kind: "lost" } }

      expect(response).to redirect_to("/crm/pipeline")
      expect(Appwork::Crm::Stage.ordered.last).to have_attributes(name: "Churned", kind: "lost", position: 6)

      post "/crm/pipeline", params: { stage: { name: "", kind: "open" } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(page.at("#form_errors").text).to include("Name can't be blank")
    end

    it "renames a stage and changes its kind" do
      patch "/crm/pipeline/#{stage(:negotiation).id}", params: { stage: { name: "Contract", kind: "won" } }

      expect(Appwork::Crm::Stage.find_by!(name: "Contract")).to be_won
      follow_redirect!
      expect(page.text).to include("Contract saved.")
    end

    it "says why the last open stage keeps its kind" do
      %i[qualification proposal].each { |name| stage(name).update!(kind: :lost) }

      patch "/crm/pipeline/#{stage(:negotiation).id}", params: { stage: { name: "Negotiation", kind: "lost" } }

      expect(stage(:negotiation)).to be_open
      follow_redirect!
      expect(page.at("#alert").text).to include("only open stage")
    end

    it "moves a stage up and down" do
      patch "/crm/pipeline/#{stage(:lost).id}/move", params: { direction: "up" }
      patch "/crm/pipeline/#{stage(:qualification).id}/move", params: { direction: "down" }

      expect(Appwork::Crm::Stage.ordered.map(&:name)).to eq(%w[Proposal Qualification Negotiation Lost Won])
    end

    it "deletes an unused stage, and refuses one a deal is at, saying why" do
      create(:appwork_crm_deal, stage: stage(:proposal))

      delete "/crm/pipeline/#{stage(:negotiation).id}"
      expect(Appwork::Crm::Stage.exists?(name: "Negotiation")).to be(false)

      delete "/crm/pipeline/#{stage(:proposal).id}"
      expect(Appwork::Crm::Stage.exists?(name: "Proposal")).to be(true)
      follow_redirect!
      expect(page.at("#alert").text).to include("Proposal has 1 deal; move it to another stage first.")
    end
  end

  it "converts a lead into a contact, company and deal, landing on the deal" do
    lead = create(:appwork_crm_lead, first_name: "Daniel", company_name: "Harbourview Logistics")

    post "/crm/leads/#{lead.id}/convert", params: { deal: { name: "Basic Training — January", amount: "600" } }

    deal = Appwork::Crm::Deal.last
    expect(response).to redirect_to("/crm/deals/#{deal.id}")
    expect(deal.company.name).to eq("Harbourview Logistics")
    expect(lead.reload).to be_converted
  end

  it "converts a lead whose email a contact has, linking the deal to that contact and saying so" do
    contact = create(:appwork_crm_contact, first_name: "Daniel", last_name: "Okafor", email: "daniel@harbourview.example")
    lead = create(:appwork_crm_lead, first_name: "Danny", last_name: "Okafor", email: "Daniel@harbourview.example")

    post "/crm/leads/#{lead.id}/convert", params: { deal: { name: "Basic Training — January", amount: "600" } }

    deal = Appwork::Crm::Deal.last
    expect(response).to redirect_to("/crm/deals/#{deal.id}")
    expect(flash[:notice]).to eq("Danny Okafor converted, linked to the existing contact Daniel Okafor (daniel@harbourview.example).")
    expect(deal.contact).to eq(contact)
    expect(lead.reload).to have_attributes(status: "converted", contact: contact)
    expect(Appwork::Crm::Contact.count).to eq(1)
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
      post "/crm/contacts", params: { contact: { first_name: "Eve", company_id: company.id } }
    end

    expect(Appwork::Crm::Contact.last.company).to be_nil
  end

  describe "activity" do
    it "logs activity on a record, authored by the signed-in user, back on its screen" do
      contact = create(:appwork_crm_contact)

      post "/crm/activities", params: { activity: { subject_type: "Appwork::Crm::Contact", subject_id: contact.id, kind: "call", body: "Left a voicemail" } }

      expect(response).to redirect_to("/crm/contacts/#{contact.id}")
      expect(contact.activities.last).to have_attributes(kind: "call", body: "Left a voicemail", author: yann)
      follow_redirect!
      expect(page.at("[data-crm=activities]").text).to include("Left a voicemail", "Yann")
    end

    it "refuses a subject that is not crm's" do
      post "/crm/activities", params: { activity: { subject_type: "Person", subject_id: yann.id, body: "x" } }

      expect(response).to have_http_status(:not_found)
    end
  end
end
