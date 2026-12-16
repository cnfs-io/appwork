module Appwork
  module Crm
    # A record tasks can be about (Task's subject)
    module WithTasks
      extend ActiveSupport::Concern

      included do
        has_many :tasks, as: :subject, dependent: :destroy
      end
    end
  end
end
