module Appwork
  module Crm
    # Who the request acts as (the controller's current_owner), for the records it creates and
    # changes (Recorded). Nil outside a request: the console, a job, seeds.
    class Current < ActiveSupport::CurrentAttributes
      attribute :actor
    end
  end
end
