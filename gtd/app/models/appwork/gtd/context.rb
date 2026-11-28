module Appwork
  module Gtd
    # Where or with what an action can be done: @home, @computer, @calls, @errands
    class Context < ApplicationRecord
      include Owned

      has_many :actions, dependent: :nullify

      validates :name, presence: true, uniqueness: { scope: %i[owner_type owner_id], case_sensitive: false }

      scope :ordered, -> { order(:position, :name) }

      def to_s = name
    end
  end
end
