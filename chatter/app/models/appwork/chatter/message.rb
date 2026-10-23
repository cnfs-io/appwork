module Appwork
  module Chatter
    class Message < ApplicationRecord
      # touch: the inbox lists the most recently active conversation first
      belongs_to :conversation, touch: true
      belongs_to :sender, polymorphic: true

      validates :content, presence: true

      default_scope { order(:created_at) }

      # Real-time delivery: every saved message is appended to its conversation's stream for
      # all subscribers (the show screen's turbo_stream_from), sender included
      after_create_commit { Delivery.call(self) }
    end
  end
end
