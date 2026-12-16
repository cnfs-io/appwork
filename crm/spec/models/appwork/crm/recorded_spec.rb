require "rails_helper"

RSpec.describe Appwork::Crm::Recorded do
  let(:yann) { create(:person, name: "Yann") }
  let(:zaki) { create(:person, name: "Zaki") }

  describe "who made and changed it" do
    it "stamps the request's actor as creator, then as updater on each change" do
      Appwork::Crm::Current.set(actor: yann) { @company = create(:appwork_crm_company, name: "Harbourview Logistics") }
      expect(@company).to have_attributes(creator: yann, updater: yann)

      Appwork::Crm::Current.set(actor: zaki) { @company.update!(industry: "Healthcare") }
      expect(@company.reload).to have_attributes(creator: yann, updater: zaki)
    end

    it "leaves them blank without an actor (the console, a job)" do
      expect(create(:appwork_crm_contact)).to have_attributes(creator: nil, updater: nil)
    end
  end

  describe "events" do
    it "announces created, updated (attribute names only) and destroyed" do
      contact = nil
      heard = events do
        Appwork::Crm::Current.set(actor: yann) do
          contact = create(:appwork_crm_contact, first_name: "Daniel", email: "daniel@harbourview.example")
          contact.update!(email: "daniel.okafor@example.com")
          contact.destroy!
        end
      end

      expect(heard.map(&:first)).to eq(%w[created updated destroyed].map { |verb| "crm.contact.#{verb}" })
      expect(heard.map(&:last)).to all(include(id: contact.id, actor: yann.to_gid_param))
      expect(heard[1].last[:changed]).to eq([ "email" ])
      expect(heard.flat_map { |_, payload| payload.values }.join).not_to include("ripley")
    end

    it "announces no update that changed nothing (a touch, a save of the same values)" do
      contact = create(:appwork_crm_contact, first_name: "Daniel")

      heard = events do
        contact.touch
        contact.update!(first_name: "Daniel")
        contact.update!(first_name: "Dan")
      end

      expect(heard).to eq([ [ "crm.contact.updated", { id: contact.id, actor: nil, changed: [ "first_name" ] } ] ])
    end

    it "announces a deal's stage change, then won or lost" do
      deal = create(:appwork_crm_deal, stage: stage(:proposal), amount: 900)

      heard = events { deal.update!(stage: stage(:won)) }

      expect(heard.map(&:first)).to include("crm.deal.stage_changed", "crm.deal.won")
      expect(heard.to_h["crm.deal.stage_changed"]).to include(from_stage_id: stage(:proposal).id, to_stage_id: stage(:won).id)
      expect(heard.to_h["crm.deal.won"]).to include(id: deal.id, amount: "900.0")
    end

    it "announces a converted lead" do
      lead = create(:appwork_crm_lead, first_name: "Daniel")

      heard = events { Appwork::Crm::ConvertLead.call(lead: lead, deal: { name: "Basic Training — January" }) }

      expect(heard.to_h["crm.lead.converted"]).to include(id: lead.id, contact_id: lead.reload.contact_id, deal_id: lead.deal_id)
    end
  end
end
