module Appwork
  module Crm
    # What the search box finds: per kind (leads, contacts, companies in company mode, deals)
    # the first `limit` records whose `search` scope matches the term (Searchable: LIKE, any
    # database), and how many match in all. Leads and deals of every status and stage.
    class Search
      LIMIT = 10

      Group = Data.define(:key, :records, :total)

      def initialize(term, limit: LIMIT)
        @term = term.to_s.strip
        @limit = limit
      end

      # Groups in a fixed order, empty ones included; none for a blank term
      def groups
        return [] if @term.empty?

        relations.map do |key, relation|
          matches = relation.search(@term)
          Group.new(key: key, records: matches.limit(@limit).to_a, total: matches.count)
        end
      end

      private

      def relations
        kinds = { leads: Lead.includes(:owner).order(created_at: :desc), contacts: Contact.includes(:company).by_name }
        kinds[:companies] = Company.by_name if Appwork::Crm.companies?
        kinds.merge(deals: Deal.includes(:stage).recent)
      end
    end
  end
end
