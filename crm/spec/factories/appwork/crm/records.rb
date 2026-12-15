FactoryBot.define do
  factory :appwork_crm_company, class: "Appwork::Crm::Company" do
    sequence(:name) { |n| "Company #{n}" }
  end

  factory :appwork_crm_contact, class: "Appwork::Crm::Contact" do
    sequence(:first_name) { |n| "Contact#{n}" }
    last_name { "Smith" }
  end

  factory :appwork_crm_lead, class: "Appwork::Crm::Lead" do
    sequence(:first_name) { |n| "Lead#{n}" }
    last_name { "Jones" }
  end

  # Specs start with the default pipeline (spec/support/stages.rb); a deal without a stage
  # gets its first open one
  factory :appwork_crm_stage, class: "Appwork::Crm::Stage" do
    sequence(:name) { |n| "Stage #{n}" }
    kind { :open }
  end

  factory :appwork_crm_deal, class: "Appwork::Crm::Deal" do
    sequence(:name) { |n| "Deal #{n}" }
    amount { 1000 }
  end

  factory :appwork_crm_activity, class: "Appwork::Crm::Activity" do
    association :subject, factory: :appwork_crm_contact
    body { "Called them" }
  end

  factory :appwork_crm_task, class: "Appwork::Crm::Task" do
    sequence(:title) { |n| "Task #{n}" }
  end
end
