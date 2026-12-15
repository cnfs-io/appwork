module Appwork
  module Crm
    class DashboardController < ApplicationController
      def show
        render Views::Dashboard::Show.new(dashboard: Dashboard.new(user: current_owner))
      end
    end
  end
end
