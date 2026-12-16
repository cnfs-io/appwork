# The dummy's users: each one has their own GTD (owners of actions, projects, contexts)
class Person < ApplicationRecord
  validates :name, presence: true
end
