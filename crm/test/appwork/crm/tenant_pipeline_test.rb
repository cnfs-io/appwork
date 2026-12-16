require "test_helper"

class Appwork::Crm::TenantPipelineTest < ActiveSupport::TestCase
  Tenant = Struct.new(:name, :owner_email)

  test "is seeded by the provisioning hook, once" do
    Appwork::Crm::Stage.delete_all

    Appwork::Crm::SEED_TENANT_PIPELINE.call(Tenant.new("Acme", "a@acme.example"))
    Appwork::Crm::SEED_TENANT_PIPELINE.call(Tenant.new("Acme", "a@acme.example"))

    assert_equal %w[Qualification Proposal Negotiation Won Lost], Appwork::Crm::Stage.ordered.pluck(:name)
  end

  # The tenanted run only (APPWORK_TENANTED=1): a tenant provisioned gets its pipeline
  if ENV["APPWORK_TENANTED"].present?
    test "is registered with partitia-tenanted and seeds each new tenant, not the platform" do
      assert_includes Partitia::Tenanted.after_provision, Appwork::Crm::SEED_TENANT_PIPELINE

      ApplicationRecord.current_tenant = nil
      Partitia::Tenanted.run_provision("t2", Tenant.new("Acme", "a@acme.example"), cleanup_on_failure: true)

      assert_equal 5, ApplicationRecord.with_tenant("t2") { Appwork::Crm::Stage.count }
      assert_nil Appwork::Crm::SEED_TENANT_PIPELINE.call(Partitia::Tenanted::PlatformContext.new("p@example.com"))
    ensure
      ApplicationRecord.destroy_tenant("t2") if ApplicationRecord.tenant_exist?("t2")
    end
  end
end
