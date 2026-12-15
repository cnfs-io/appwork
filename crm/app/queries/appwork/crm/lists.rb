module Appwork
  module Crm
    # The list screens' filters and sort (Lists::Leads, ::Contacts, ::Companies, ::Deals), on
    # partitia-ui's list base
    module Lists
      # An order by an associated record's column (a deal by its stage's position): a scalar
      # subquery, so the list's includes stay preloads (no join, which would eager-load the
      # polymorphic owner). Blanks (no associated record) last.
      def self.by_associated(model, column, foreign_key, direction)
        value = Arel::Nodes::Grouping.new(model.where(model.arel_table[model.primary_key].eq(foreign_key)).select(column).arel)
        (direction == :desc ? Arel::Nodes::Descending : Arel::Nodes::Ascending).new(value).nulls_last
      end
    end
  end
end
