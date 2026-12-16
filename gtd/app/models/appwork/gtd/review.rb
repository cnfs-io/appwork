module Appwork
  module Gtd
    # A weekly review, done: when, and anything noted
    class Review < ApplicationRecord
      include Owned
      include Partitia::Support::Announced

      before_validation { self.completed_at ||= Time.current }

      # gtd.review.completed (Rails.event, after commit; never the notes)
      after_create_commit { announce(:completed) }

      scope :latest_first, -> { order(completed_at: :desc) }
    end
  end
end
