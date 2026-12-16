require "partitia/support"
require "appwork/okf/version"
require "appwork/okf/config"
require "appwork/okf/engine"

# appwork's engines are a family: Appwork::Crm logs and instruments as appwork_crm
Partitia::Support.component_namespaces << "Appwork"

module Appwork
  module Okf
  end
end
