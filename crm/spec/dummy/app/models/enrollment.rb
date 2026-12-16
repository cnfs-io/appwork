# Host data about crm records lives in host tables (support D9): a contact enrolled in a
# program, perhaps from a deal
class Enrollment < ApplicationRecord
  belongs_to :contact, class_name: "Appwork::Crm::Contact", inverse_of: :enrollments
  belongs_to :deal, class_name: "Appwork::Crm::Deal", optional: true
end
