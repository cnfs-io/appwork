namespace :appwork do
  namespace :crm do
    desc "Create crm's default pipeline (Qualification, Proposal, Negotiation, Won, Lost) unless it has stages; " \
         "in a tenanted app, in every tenant. Re-runnable."
    task seed_stages: :environment do
      seed = lambda do |where|
        created = Appwork::Crm::Stage.seed_defaults!
        if created.empty?
          puts "appwork-crm#{where}: the pipeline already has #{Appwork::Crm::Stage.count} stages; nothing to do."
        else
          puts "appwork-crm#{where}: created the stages #{created.map(&:name).join(', ')}."
        end
      end

      # A tenanted app (partitia-tenanted): each tenant's database has its own pipeline. New
      # tenants get it when provisioned (Appwork::Crm::SEED_TENANT_PIPELINE); this catches
      # tenants made before crm was installed.
      if Appwork::Crm::Stage.respond_to?(:tenanted?) && Appwork::Crm::Stage.tenanted?
        ::ApplicationRecord.with_each_tenant { |tenant| seed.call(" (#{tenant})") }
      else
        seed.call("")
      end
    end
  end
end
