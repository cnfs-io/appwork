require "test_helper"

class Appwork::Crm::RecordsTest < ActionDispatch::IntegrationTest
  setup do
    @yann = create(:person, name: "Yann")
    @zaki = create(:person, name: "Zaki")
    sign_in @yann
  end

  test "creates a lead owned by the signed-in user, 303 to it" do
    post "/crm/leads", params: { lead: { first_name: "Priya", email: "priya@example.com", source: "referral" } }

    lead = Appwork::Crm::Lead.last

    assert_redirected_to "/crm/leads/#{lead.id}"
    assert_response :see_other
    assert_attributes lead, first_name: "Priya", owner: @yann, status: "open"
  end

  test "assigns a record to another candidate owner" do
    post "/crm/companies", params: { company: { name: "Harbourview Logistics" }, owner_gid: @zaki.to_gid.to_s }

    assert_equal @zaki, Appwork::Crm::Company.last.owner
  end

  test "ignores an owner who is not a candidate" do
    stranger = Appwork::Crm::Company.create!(name: "Not a person")
    post "/crm/companies", params: { company: { name: "Harbourview Logistics" }, owner_gid: stranger.to_gid.to_s }

    assert_equal @yann, Appwork::Crm::Company.last.owner
  end

  test "answers 422 with the errors for an invalid record" do
    post "/crm/contacts", params: { contact: { first_name: "", email: "nope" } }

    assert_response :unprocessable_content
    [ "First name can't be blank", "Email is invalid" ].each { assert_includes page.at("#form_errors").text, it }

    assert_equal "true", page.at("#contact_first_name")["aria-invalid"]
  end

  test "updates and deletes a deal" do
    deal = create(:appwork_crm_deal, name: "Old")

    patch "/crm/deals/#{deal.id}", params: { deal: { name: "New", amount: "250" } }

    assert_attributes deal.reload, name: "New", amount: 250

    delete "/crm/deals/#{deal.id}"

    assert_redirected_to "/crm/deals"
    assert_not Appwork::Crm::Deal.exists?(deal.id)
  end

  test "moves a deal to another stage" do
    deal = create(:appwork_crm_deal, stage: stage(:proposal))

    patch "/crm/deals/#{deal.id}/stage", params: { stage_id: stage(:won).id }

    assert_predicate deal.reload, :won?
    assert_predicate deal.closed_at, :present?
    follow_redirect!

    assert_includes page.text, "Moved #{deal.name} to Won."
    assert_includes page.at("#stages [aria-current=step]").text, "Won"
  end

  test "says why a deal cannot move to a stage that is not there" do
    deal = create(:appwork_crm_deal)

    patch "/crm/deals/#{deal.id}/stage", params: { stage_id: 0 }

    assert_equal stage(:qualification), deal.reload.stage
    follow_redirect!

    assert_includes page.at("#alert").text, "Stage must exist"
  end

  test "creates a deal at the stage the form chose, else the first open one" do
    post "/crm/deals", params: { deal: { name: "Picked", stage_id: stage(:negotiation).id } }
    post "/crm/deals", params: { deal: { name: "Default" } }

    assert_equal stage(:negotiation), Appwork::Crm::Deal.find_by!(name: "Picked").stage
    assert_equal stage(:qualification), Appwork::Crm::Deal.find_by!(name: "Default").stage
  end

  test "the pipeline adds a stage at the end, and answers 422 without a name" do
    post "/crm/pipeline", params: { stage: { name: "Churned", kind: "lost" } }

    assert_redirected_to "/crm/pipeline"
    assert_attributes Appwork::Crm::Stage.ordered.last, name: "Churned", kind: "lost", position: 6

    post "/crm/pipeline", params: { stage: { name: "", kind: "open" } }

    assert_response :unprocessable_content
    assert_includes page.at("#form_errors").text, "Name can't be blank"
  end

  test "the pipeline renames a stage and changes its kind" do
    patch "/crm/pipeline/#{stage(:negotiation).id}", params: { stage: { name: "Contract", kind: "won" } }

    assert_predicate Appwork::Crm::Stage.find_by!(name: "Contract"), :won?
    follow_redirect!

    assert_includes page.text, "Contract saved."
  end

  test "the pipeline says why the last open stage keeps its kind" do
    %i[qualification proposal].each { |name| stage(name).update!(kind: :lost) }

    patch "/crm/pipeline/#{stage(:negotiation).id}", params: { stage: { name: "Negotiation", kind: "lost" } }

    assert_predicate stage(:negotiation), :open?
    follow_redirect!

    assert_includes page.at("#alert").text, "only open stage"
  end

  test "the pipeline moves a stage up and down" do
    patch "/crm/pipeline/#{stage(:lost).id}/move", params: { direction: "up" }
    patch "/crm/pipeline/#{stage(:qualification).id}/move", params: { direction: "down" }

    assert_equal %w[Proposal Qualification Negotiation Lost Won], Appwork::Crm::Stage.ordered.map(&:name)
  end

  test "the pipeline deletes an unused stage, and refuses one a deal is at, saying why" do
    create(:appwork_crm_deal, stage: stage(:proposal))

    delete "/crm/pipeline/#{stage(:negotiation).id}"

    assert_not Appwork::Crm::Stage.exists?(name: "Negotiation")

    delete "/crm/pipeline/#{stage(:proposal).id}"

    assert Appwork::Crm::Stage.exists?(name: "Proposal")
    follow_redirect!

    assert_includes page.at("#alert").text, "Proposal has 1 deal; move it to another stage first."
  end

  test "converts a lead into a contact, company and deal, landing on the deal" do
    lead = create(:appwork_crm_lead, first_name: "Daniel", company_name: "Harbourview Logistics")

    post "/crm/leads/#{lead.id}/convert", params: { deal: { name: "Basic Training — January", amount: "600" } }

    deal = Appwork::Crm::Deal.last

    assert_redirected_to "/crm/deals/#{deal.id}"
    assert_equal "Harbourview Logistics", deal.company.name
    assert_predicate lead.reload, :converted?
  end

  test "converts a lead whose email a contact has, linking the deal to that contact and saying so" do
    contact = create(:appwork_crm_contact, first_name: "Daniel", last_name: "Okafor", email: "daniel@harbourview.example")
    lead = create(:appwork_crm_lead, first_name: "Danny", last_name: "Okafor", email: "Daniel@harbourview.example")

    post "/crm/leads/#{lead.id}/convert", params: { deal: { name: "Basic Training — January", amount: "600" } }

    deal = Appwork::Crm::Deal.last

    assert_redirected_to "/crm/deals/#{deal.id}"
    assert_equal "Danny Okafor converted, linked to the existing contact Daniel Okafor (daniel@harbourview.example).", flash[:notice]
    assert_equal contact, deal.contact
    assert_attributes lead.reload, status: "converted", contact: contact
    assert_equal 1, Appwork::Crm::Contact.count
  end

  test "says why a lead cannot be converted" do
    lead = create(:appwork_crm_lead, status: :disqualified)

    post "/crm/leads/#{lead.id}/convert"

    follow_redirect!

    assert_includes page.at("#alert").text, "Only a lead that is neither converted nor disqualified"
  end

  test "keeps company_id out of a contact in individual mode" do
    company = create(:appwork_crm_company)
    with_mode("individual") do
      post "/crm/contacts", params: { contact: { first_name: "Eve", company_id: company.id } }
    end

    assert_nil Appwork::Crm::Contact.last.company
  end

  test "logs activity on a record, authored by the signed-in user, back on its screen" do
    contact = create(:appwork_crm_contact)

    post "/crm/activities", params: { activity: { subject_type: "Appwork::Crm::Contact", subject_id: contact.id, kind: "call", body: "Left a voicemail" } }

    assert_redirected_to "/crm/contacts/#{contact.id}"
    assert_attributes contact.activities.last, kind: "call", body: "Left a voicemail", author: @yann
    follow_redirect!
    [ "Left a voicemail", "Yann" ].each { assert_includes page.at("[data-crm=activities]").text, it }
  end

  test "refuses an activity whose subject is not crm's" do
    post "/crm/activities", params: { activity: { subject_type: "Person", subject_id: @yann.id, body: "x" } }

    assert_response :not_found
  end
end
