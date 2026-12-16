module Appwork
  module Crm
    # A person the business deals with: at a company (company mode) or on their own
    class Contact < ApplicationRecord
      include Owned
      include Recorded
      include PersonName
      include WithActivities
      include WithTasks
      include Searchable

      belongs_to :company, optional: true
      has_many :deals, dependent: :nullify
      has_one :lead, dependent: :nullify # the lead it was converted from, if any

      searchable :first_name, :last_name, :email, :phone

      # Hosts extend this model here (Partitia::Support.extend_model, support D9): always the
      # last statement
      extension_point
    end
  end
end
