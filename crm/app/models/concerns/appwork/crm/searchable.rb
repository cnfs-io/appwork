module Appwork
  module Crm
    # The `search` scope (the search screen, each list's text filter): any of the columns
    # contains the term, case-insensitively. Arel's match: LIKE on SQLite (our apps') and
    # MySQL, ILIKE on Postgres; % and _ in the term are literal. A block adds conditions on the
    # term (an Arel node: a subquery on another record's search).
    #
    #   searchable :name, :website
    #   searchable(:name) { |term| arel_table[:contact_id].in(Contact.search(term).select(:id).arel) }
    #
    # SQLite's FTS5 is the later option when LIKE over a table scan gets slow.
    module Searchable
      extend ActiveSupport::Concern

      class_methods do
        def searchable(*columns, &more)
          scope :search, lambda { |term|
            term = term.to_s.strip
            next all if term.empty?

            pattern = "%#{sanitize_sql_like(term)}%"
            condition = columns.map { |column| arel_table[column].matches(pattern, "\\") }.reduce(:or)
            condition = condition.or(instance_exec(term, &more)) if more
            where(condition)
          }
        end
      end
    end
  end
end
