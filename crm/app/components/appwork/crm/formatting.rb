module Appwork
  module Crm
    # Formatting crm's views and components share
    module Formatting
      include Phlex::Rails::Helpers::NumberToCurrency

      private

      # An amount in the configured currency, whole units ($1,200; EUR 1,200)
      def money(amount)
        currency = Appwork::Crm.config.currency
        number_to_currency(amount || 0, unit: currency == "USD" ? "$" : "#{currency} ", precision: 0)
      end
    end
  end
end
