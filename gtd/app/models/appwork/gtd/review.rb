module Appwork
  module Gtd
    # A weekly review, done: when, and anything noted
    class Review < ApplicationRecord
      include Owned

      before_validation { self.completed_at ||= Time.current }

      scope :latest_first, -> { order(completed_at: :desc) }
    end
  end
end
