# The tenanted run (APPWORK_TENANTED=1, test/dummy/config/application.rb): the dummy is a
# partitia-tenanted host with one tenant, t1, made fresh for the run, and every test and
# request runs inside it. The tenant's database isn't rolled back per test (a transaction
# can't span the tenant's pool and the test's), so each test empties its tables after.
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

  # Inside the tenant before any other setup; out of it, emptied, after every teardown
  def before_setup
    ApplicationRecord.current_tenant = TENANT
    super
  end

  def after_teardown
    super
  ensure
    ApplicationRecord.current_tenant = nil
    TenantedRun.empty_tenant!
  end
end

Rails.application.config.active_record_tenanted.tenant_resolver = ->(_request) { TenantedRun::TENANT }

FileUtils.rm_rf(Rails.root.join("storage/tenanted"))
ActiveRecord::Migration.suppress_messages { ApplicationRecord.create_tenant(TenantedRun::TENANT) }

ActiveSupport.on_load(:active_support_test_case) { include TenantedRun }
