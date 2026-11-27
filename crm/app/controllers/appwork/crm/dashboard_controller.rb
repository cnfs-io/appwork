module Appwork
  module Crm
    class DashboardController < ApplicationController
      def show
        render Views::Dashboard::Show.new(dashboard: Dashboard.new)
      end
    end
  end
end
