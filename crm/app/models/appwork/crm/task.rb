module Appwork
  module Crm
    # A follow-up for someone (its assignee, any host model) to do, by a day or whenever: about
    # a lead, contact, company or deal, or standing alone. todo → in progress → done;
    # completed_at is stamped when it is done and cleared when it reopens.
    class Task < ApplicationRecord
      include Partitia::Support::Recorded

      SUBJECT_TYPES = Activity::SUBJECT_TYPES

      enum :status, { todo: 0, in_progress: 1, done: 2 }, validate: true

      belongs_to :subject, polymorphic: true, optional: true
      belongs_to :assignee, polymorphic: true, optional: true

      validates :title, presence: true
      validates :subject_type, inclusion: { in: SUBJECT_TYPES }, allow_nil: true

      before_validation(on: :create) { self.assignee ||= Partitia::Support::Current.actor }
      before_save :stamp_completed_at, if: :will_save_change_to_status?
      # crm.task.completed (subject_type, subject_id, assignee), when it becomes done
      after_commit :announce_completed, on: %i[create update], if: -> { saved_change_to_status?(to: "done") }

      scope :open, -> { where.not(status: :done) }
      scope :assigned_to, ->(assignee) { where(assignee: assignee) }
      # Open tasks by their due day (`today` is the caller's: the app's time zone by default)
      scope :overdue, ->(today = Date.current) { open.where(due_on: ...today) }
      scope :due_today, ->(today = Date.current) { open.where(due_on: today) }
      scope :upcoming, ->(today = Date.current) { open.where(due_on: (today + 1)..) }
      scope :undated, -> { open.where(due_on: nil) }
      # Soonest first, undated last
      scope :by_due, -> { order(arel_table[:due_on].asc.nulls_last, :id) }
      scope :recently_completed, -> { done.order(completed_at: :desc, id: :desc) }

      def assignee_label = Appwork::Crm.owner_label(assignee)

      def overdue?(today = Date.current) = !done? && due_on.present? && due_on < today

      def to_s = title

      private

      def stamp_completed_at
        self.completed_at = done? ? (completed_at || Time.current) : nil
      end

      def announce_completed
        announce(:completed, subject_type: subject_type, subject_id: subject_id, assignee: assignee&.to_gid_param)
      end

      # Hosts extend this model here (Partitia::Support.extend_model, support D9): always the
      # last statement
      extension_point
    end
  end
end
