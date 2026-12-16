module Appwork
  module Gtd
    # A desired outcome that takes more than one action. An active project with no next
    # action is stalled: the weekly review surfaces it.
    class Project < ApplicationRecord
      include Owned
      include Partitia::Support::Announced

      enum :status, { active: 0, someday: 1, done: 2, dropped: 3 }, validate: true

      # Deleting a project keeps its actions, done ones included (their history): they stay,
      # with no project
      has_many :actions, dependent: :nullify

      validates :name, presence: true

      before_save { self.completed_at = done? ? (completed_at || Time.current) : nil if will_save_change_to_status? }

      # Made from an inbox item (Clarify), for gtd.project.created
      attribute :from_action, :boolean, default: false

      # gtd.project.created and gtd.project.completed (Rails.event, after commit; never the name)
      after_create_commit { announce(:created, from_action: from_action) }
      after_commit(on: %i[create update], if: -> { saved_change_to_status?(to: "done") }) { announce(:completed) }

      scope :ordered, -> { order(:name) }
      scope :stalled, -> { active.where.not(id: Action.next_up.where.not(project_id: nil).select(:project_id)) }

      def stalled? = active? && actions.next_up.none?

      def to_s = name

      # Hosts extend this model here (Partitia::Support.extend_model, support D9): always the
      # last statement
      extension_point
    end
  end
end
