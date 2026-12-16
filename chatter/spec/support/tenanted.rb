# The tenanted run (APPWORK_TENANTED=1, spec/dummy/config/application.rb): the dummy is a
# partitia-tenanted host with one tenant, t1, made fresh for the run, and every example and
# request runs inside it. The tenant's database isn't rolled back per example (a transaction
# can't span the tenant's pool and the test's), so each example empties its tables after.
return if ENV["APPWORK_TENANTED"].blank?

require "fileutils"

module TenantedRun
  TENANT = "t1"

  def self.empty_tenant!
    ApplicationRecord.with_tenant(TENANT) do
      connection = ApplicationRecord.lease_connection
      connection.disable_referential_integrity do
        (connection.tables - %w[schema_migrations ar_internal_metadata]).each do |table|
          connection.execute("DELETE FROM #{connection.quote_table_name(table)}")
        end
      end
    end
  end
end

Rails.application.config.active_record_tenanted.tenant_resolver = ->(_request) { TenantedRun::TENANT }

RSpec.configure do |config|
  config.before(:suite) do
    FileUtils.rm_rf(Rails.root.join("storage/tenanted"))
    ActiveRecord::Migration.suppress_messages { ApplicationRecord.create_tenant(TenantedRun::TENANT) }
  end

  config.prepend_before { ApplicationRecord.current_tenant = TenantedRun::TENANT }

  config.append_after do
    ApplicationRecord.current_tenant = nil
    TenantedRun.empty_tenant!
  end
end
