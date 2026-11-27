# The dummy's users: who works the CRM (owners and activity authors)
class Person < ApplicationRecord
  validates :name, presence: true
end
