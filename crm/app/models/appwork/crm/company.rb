module Appwork
  module Crm
    # An organisation contacts work at and deals are made with (company mode)
    class Company < ApplicationRecord
      include Owned
      include Recorded
      include WithActivities
      include WithTasks

      has_many :contacts, dependent: :nullify
      has_many :deals, dependent: :nullify

      validates :name, presence: true

      scope :by_name, -> { order(:name) }
      scope :search, ->(q) { q.blank? ? all : where("LOWER(name) LIKE ?", "%#{sanitize_sql_like(q.strip.downcase)}%") }

      def to_s = name
    end
  end
end
