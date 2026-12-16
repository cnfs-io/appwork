require "test_helper"

class Appwork::Crm::HistoryTest < ActionDispatch::IntegrationTest
  setup do
    @yann = create(:person, name: "Yann")
    sign_in @yann
  end

  test "stamps the signed-in user as creator and updater, and shows it on the record" do
    post "/crm/companies", params: { company: { name: "Harbourview Logistics" } }

    company = Appwork::Crm::Company.last

    assert_attributes company, creator: @yann, updater: @yann
    get "/crm/companies/#{company.id}"

    assert page.at("#record_history").text.start_with?("Created by Yann on"), page.at("#record_history").text
  end

  test "says only when, for a record made without anyone signed in" do
    deal = create(:appwork_crm_deal)

    get "/crm/deals/#{deal.id}"

    assert page.at("#record_history").text.start_with?("Created on"), page.at("#record_history").text
  end
end
