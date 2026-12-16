require "test_helper"

class Appwork::Crm::RecordedTest < ActiveSupport::TestCase
  setup do
    @yann = create(:person, name: "Yann")
    @zaki = create(:person, name: "Zaki")
  end

  test "stamps the request's actor as creator, then as updater on each change" do
    company = Partitia::Support::Current.set(actor: @yann) { create(:appwork_crm_company, name: "Harbourview Logistics") }

    assert_attributes company, creator: @yann, updater: @yann

    Partitia::Support::Current.set(actor: @zaki) { company.update!(industry: "Healthcare") }

    assert_attributes company.reload, creator: @yann, updater: @zaki
  end

  test "leaves them blank without an actor (the console, a job)" do
    assert_attributes create(:appwork_crm_contact), creator: nil, updater: nil
  end

  test "announces created, updated (attribute names only) and destroyed" do
    contact = nil
    heard = crm_events do
      Partitia::Support::Current.set(actor: @yann) do
        contact = create(:appwork_crm_contact, first_name: "Daniel", email: "daniel@harbourview.example")
        contact.update!(email: "daniel.okafor@example.com")
        contact.destroy!
      end
    end

    assert_equal(%w[created updated destroyed].map { |verb| "crm.contact.#{verb}" }, heard.map(&:first))
    # who is the event's context (the principal), not its payload
    heard.each { |_, payload| assert_equal({ id: contact.id }, payload.except(:changed)) }
    assert_equal [ "email" ], heard[1].last[:changed]
    refute_includes heard.flat_map { |_, payload| payload.values }.join, "ripley"
  end

  test "announces no update that changed nothing (a touch, a save of the same values)" do
    contact = create(:appwork_crm_contact, first_name: "Daniel")

    heard = crm_events do
      contact.touch
      contact.update!(first_name: "Daniel")
      contact.update!(first_name: "Dan")
    end

    assert_equal [ [ "crm.contact.updated", { id: contact.id, changed: [ "first_name" ] } ] ], heard
  end

  test "announces a deal's stage change, then won or lost" do
    deal = create(:appwork_crm_deal, stage: stage(:proposal), amount: 900)

    assert_events_reported([
      { name: "crm.deal.stage_changed", payload: { from_stage_id: stage(:proposal).id, to_stage_id: stage(:won).id } },
      { name: "crm.deal.won", payload: { id: deal.id, amount: "900.0", contact_id: deal.contact_id } }
    ]) { deal.update!(stage: stage(:won)) }
  end

  test "announces a converted lead" do
    lead = create(:appwork_crm_lead, first_name: "Daniel")

    event = assert_event_reported("crm.lead.converted", payload: { id: lead.id }) do
      Appwork::Crm::ConvertLead.call(lead: lead, deal: { name: "Basic Training — January" })
    end

    lead.reload

    assert_equal({ contact_id: lead.contact_id, deal_id: lead.deal_id }, event[:payload].slice(:contact_id, :deal_id))
  end
end
