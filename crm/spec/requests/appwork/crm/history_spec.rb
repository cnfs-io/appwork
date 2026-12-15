require "rails_helper"

RSpec.describe "Appwork::Crm record history", type: :request do
  let(:ada) { create(:person, name: "Ada") }

  def page = Nokogiri::HTML(response.body)

  before { sign_in ada }

  it "stamps the signed-in user as creator and updater, and shows it on the record" do
    post "/crm/companies", params: { company: { name: "Acme" } }

    company = Appwork::Crm::Company.last
    expect(company).to have_attributes(creator: ada, updater: ada)
    get "/crm/companies/#{company.id}"
    expect(page.at("#record_history").text).to start_with("Created by Ada on")
  end

  it "says only when, for a record made without anyone signed in" do
    deal = create(:appwork_crm_deal)

    get "/crm/deals/#{deal.id}"

    expect(page.at("#record_history").text).to start_with("Created on")
  end
end
