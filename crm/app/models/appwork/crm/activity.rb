module Appwork
  module Crm
    # Something that happened with a lead, contact, company or deal: a note, call, email or
    # meeting, by its author (any host model)
    class Activity < ApplicationRecord
      SUBJECT_TYPES = %w[Appwork::Crm::Lead Appwork::Crm::Contact Appwork::Crm::Company Appwork::Crm::Deal].freeze

      enum :kind, { note: 0, call: 1, email: 2, meeting: 3 }, validate: true

      belongs_to :subject, polymorphic: true
      belongs_to :author, polymorphic: true, optional: true

      validates :body, presence: true
      validates :subject_type, inclusion: { in: SUBJECT_TYPES }

      before_validation { self.occurred_at ||= Time.current }

      scope :recent, -> { order(occurred_at: :desc, id: :desc) }

      def author_label = Appwork::Crm.owner_label(author)

      # Hosts extend this model here (Partitia::Support.extend_model, support D9): always the
      # last statement
      extension_point
    end
  end
end
