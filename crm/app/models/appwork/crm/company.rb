module Appwork
  module Crm
    # An organisation contacts work at and deals are made with (company mode)
    class Company < ApplicationRecord
      include Owned
      include Partitia::Support::Recorded
      include WithActivities
      include WithTasks
      include Searchable

      has_many :contacts, dependent: :nullify
      has_many :deals, dependent: :nullify

      validates :name, presence: true

      scope :by_name, -> { order(:name) }
      searchable :name, :website, :industry

      def to_s = name

      # Hosts extend this model here (Partitia::Support.extend_model, support D9): always the
      # last statement
      extension_point
    end
  end
end
