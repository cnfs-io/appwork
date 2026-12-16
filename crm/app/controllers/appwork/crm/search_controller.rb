module Appwork
  module Crm
    # One search box (in crm's section tabs) across leads, contacts, companies and deals:
    # the matches grouped by kind, each group linking to its list filtered the same way
    class SearchController < ApplicationController
      partitia_rate_limit :appwork_crm_search, only: :show

      def show
        q = params[:q].is_a?(String) ? params[:q].strip.first(Partitia::Ui::List::TextFilter::MAX_LENGTH) : ""
        render Views::Search::Show.new(q: q, groups: Search.new(q).groups)
      end
    end
  end
end
