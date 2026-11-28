require "partitia/support"

module Appwork
  module Gtd
    # gtd's settings (anyway_config): config/appwork_gtd.yml -> credentials.appwork_gtd ->
    # ENV["APPWORK_GTD_*"] (partitia ARCHITECTURE §4: one config class per engine).
    #
    #   * review_interval_days — how often the weekly review is due (the Review tab says
    #                            when it is overdue)
    #   * waiting_stale_days   — a waiting-for older than this is flagged in the review
    class Config < Partitia::Support::Config
      config_name :appwork_gtd

      attr_config review_interval_days: 7, waiting_stale_days: 7

      coerce_types review_interval_days: :integer, waiting_stale_days: :integer
    end
  end
end
