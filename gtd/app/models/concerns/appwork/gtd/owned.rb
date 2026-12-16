module Appwork
  module Gtd
    # A record in one person's GTD (any host model: gtd never names one). Everything is read
    # through owned_by, so one owner never sees another's.
    module Owned
      extend ActiveSupport::Concern

      included do
        belongs_to :owner, polymorphic: true

        scope :owned_by, ->(owner) { where(owner: owner) }
      end

      private

      # A record this one points at must exist ("must exist", not a foreign-key error) and be
      # the same owner's
      def same_owner(*associations)
        associations.each do |name|
          other = public_send(name)
          if other.nil?
            errors.add(name, :required) if public_send(self.class.reflect_on_association(name).foreign_key).present?
          elsif other.owner_type != owner_type || other.owner_id != owner_id
            errors.add(name, :invalid)
          end
        end
      end
    end
  end
end
