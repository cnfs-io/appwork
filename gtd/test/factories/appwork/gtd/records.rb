FactoryBot.define do
  factory :appwork_gtd_context, class: "Appwork::Gtd::Context" do
    sequence(:name) { |n| "@place#{n}" }
    association :owner, factory: :person
  end

  factory :appwork_gtd_project, class: "Appwork::Gtd::Project" do
    sequence(:name) { |n| "Project #{n}" }
    association :owner, factory: :person
  end

  factory :appwork_gtd_action, class: "Appwork::Gtd::Action" do
    sequence(:title) { |n| "Action #{n}" }
    association :owner, factory: :person
  end
end
