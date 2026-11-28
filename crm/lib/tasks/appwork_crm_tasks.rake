namespace :appwork do
  namespace :crm do
    desc "Create crm's default pipeline (Qualification, Proposal, Negotiation, Won, Lost) unless it has stages. Re-runnable."
    task seed_stages: :environment do
      created = Appwork::Crm::Stage.seed_defaults!
      if created.empty?
        puts "appwork-crm: the pipeline already has #{Appwork::Crm::Stage.count} stages; nothing to do."
      else
        puts "appwork-crm: created the stages #{created.map(&:name).join(', ')}."
      end
    end
  end
end
