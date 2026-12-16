require "rails_helper"

RSpec.describe "a tenant's pipeline" do
  it "is seeded by the provisioning hook, once" do
    Appwork::Crm::Stage.delete_all

    Appwork::Crm::SEED_TENANT_PIPELINE.call(Struct.new(:name, :owner_email).new("Acme", "a@acme.example"))
    Appwork::Crm::SEED_TENANT_PIPELINE.call(Struct.new(:name, :owner_email).new("Acme", "a@acme.example"))

    expect(Appwork::Crm::Stage.ordered.pluck(:name)).to eq(%w[Qualification Proposal Negotiation Won Lost])
  end

  # The tenanted run only (APPWORK_TENANTED=1): a tenant provisioned gets its pipeline
  context "in a tenanted app", if: ENV["APPWORK_TENANTED"].present? do
    it "is registered with partitia-tenanted and seeds each new tenant, not the platform" do
      expect(Partitia::Tenanted.after_provision).to include(Appwork::Crm::SEED_TENANT_PIPELINE)

      ApplicationRecord.current_tenant = nil
      Partitia::Tenanted.run_provision("t2", Struct.new(:name, :owner_email).new("Acme", "a@acme.example"), cleanup_on_failure: true)

      expect(ApplicationRecord.with_tenant("t2") { Appwork::Crm::Stage.count }).to eq(5)
      expect(Appwork::Crm::SEED_TENANT_PIPELINE.call(Partitia::Tenanted::PlatformContext.new("p@example.com"))).to be_nil
    ensure
      ApplicationRecord.destroy_tenant("t2") if ApplicationRecord.tenant_exist?("t2")
    end
  end
end
