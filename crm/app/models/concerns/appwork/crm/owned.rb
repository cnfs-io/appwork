module Appwork
  module Crm
    # A record someone in the host app is responsible for (any host model: crm never names
    # one). Optional: a record made from the console may have no owner.
    module Owned
      extend ActiveSupport::Concern

      included do
        belongs_to :owner, polymorphic: true, optional: true
      end

      def owner_label = Appwork::Crm.owner_label(owner)
    end
  end
end
