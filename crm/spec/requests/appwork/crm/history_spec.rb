require "rails_helper"

RSpec.describe "Appwork::Crm record history", type: :request do
  let(:yann) { create(:person, name: "Yann") }

  def page = Nokogiri::HTML(response.body)

  before { sign_in yann }

  it "stamps the signed-in user as creator and updater, and shows it on the record" do
    post "/crm/companies", params: { company: { name: "Harbourview Logistics" } }

    company = Appwork::Crm::Company.last
    expect(company).to have_attributes(creator: yann, updater: yann)
    get "/crm/companies/#{company.id}"
    expect(page.at("#record_history").text).to start_with("Created by Yann on")
  end

  it "says only when, for a record made without anyone signed in" do
    deal = create(:appwork_crm_deal)

    get "/crm/deals/#{deal.id}"

    expect(page.at("#record_history").text).to start_with("Created on")
  end
end
