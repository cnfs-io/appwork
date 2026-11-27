module Appwork
  module Crm
    # A record activity is logged against (Activity's subject)
    module WithActivities
      extend ActiveSupport::Concern

      included do
        has_many :activities, -> { order(occurred_at: :desc, id: :desc) }, as: :subject, dependent: :destroy
      end
    end
  end
end
