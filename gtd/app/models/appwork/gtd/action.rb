module Appwork
  module Gtd
    # Anything captured: it starts in the inbox and, once clarified (Clarify), is a next
    # action (optionally in a context and a project, deferred to a start day, due on a day),
    # waiting for someone, someday/maybe, or done
    class Action < ApplicationRecord
      include Owned
      include Partitia::Support::Announced

      enum :status, { inbox: 0, next: 1, waiting: 2, someday: 3, done: 4 }, validate: true, scopes: false

      belongs_to :project, optional: true
      belongs_to :context, optional: true

      validates :title, presence: true
      validate { same_owner(:project, :context) }

      before_save :stamp_status_times, if: :will_save_change_to_status?

      # gtd.action.captured and gtd.action.completed (Rails.event, after commit; the id only)
      after_create_commit(if: :inbox?) { announce(:captured) }
      after_commit(on: %i[create update], if: -> { saved_change_to_status?(to: "done") }) { announce(:completed) }

      # enum scopes are off: `next` is a keyword and `done` reads oddly on Project's side
      scope :in_status, ->(status) { where(status: status) }
      scope :next_up, -> { in_status(:next).where(start_on: nil).or(in_status(:next).where(start_on: ..Date.current)) }
      scope :deferred, -> { in_status(:next).where(start_on: (Date.current + 1)..) }
      scope :open, -> { where.not(status: %i[done]) }
      scope :due_by, ->(day) { open.where(due_on: ..day) }
      scope :recent, -> { order(created_at: :desc) }
      scope :by_due, -> { order(Arel.sql("due_on IS NULL"), :due_on, :created_at) }

      def overdue? = due_on.present? && due_on < Date.current && !done?

      def deferred? = next? && start_on.present? && start_on > Date.current

      def to_s = title

      private

      def stamp_status_times
        self.completed_at = done? ? (completed_at || Time.current) : nil
        self.waiting_since = waiting? ? (waiting_since || Time.current) : nil
      end

      # Hosts extend this model here (Partitia::Support.extend_model, support D9): always the
      # last statement
      extension_point
    end
  end
end
