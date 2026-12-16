require "partitia/support"

module Appwork
  module Crm
    # crm's settings (anyway_config): config/appwork_crm.yml -> credentials.appwork_crm ->
    # ENV["APPWORK_CRM_*"] (partitia ARCHITECTURE §4: one config class per engine).
    #
    # mode: whom the app sells to.
    #   * company    — B2B: contacts work at companies, deals are with a company; the
    #                  Companies screens are on, converting a lead finds or makes its company.
    #   * individual — B2C: contacts are people in their own right; no Companies screens,
    #                  company fields are hidden and a lead converts to a contact and a deal.
    # The tables are the same in both modes (company_id is always nullable), so switching
    # mode loses nothing.
    #
    # sources: where a lead may come from (Lead#source), in the order the screens offer them.
    # Each shows as appwork_crm.leads.sources.<source>, else humanized; ENV takes a comma
    # list (APPWORK_CRM_SOURCES=website,referral,guest_event).
    class Config < Partitia::Support::Config
      MODES = %w[company individual].freeze
      SOURCES = %w[website referral event outbound partner other].freeze

      config_name :appwork_crm

      attr_config mode: "company", currency: "USD", sources: SOURCES

      coerce_types sources: { type: :string, array: true }

      on_load { raise_validation_error("mode must be one of #{MODES.join(', ')}, not #{mode.inspect}") unless MODES.include?(mode.to_s) }

      def companies? = mode.to_s == "company"
    end
  end
end
