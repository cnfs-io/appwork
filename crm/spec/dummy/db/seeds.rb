# A small book of business, so every screen has something on it. Re-runnable.
ada, grace = %w[Ada Grace].map { |name| Person.find_or_create_by!(name: name) }
Person.find_or_create_by!(name: "Linus")

# The default pipeline (what bin/rails appwork:crm:seed_stages makes), when there is none
Appwork::Crm::Stage.seed_defaults!

if Appwork::Crm::Lead.exists?
  puts "Already seeded."
  return
end

acme = Appwork::Crm::Company.create!(name: "Acme Corp", industry: "Manufacturing", website: "acme.example", owner: ada)
globex = Appwork::Crm::Company.create!(name: "Globex", industry: "Logistics", website: "globex.example", owner: grace)

wile = Appwork::Crm::Contact.create!(first_name: "Wile", last_name: "Coyote", email: "wile@acme.example", title: "Head of R&D", company: acme, owner: ada)
hank = Appwork::Crm::Contact.create!(first_name: "Hank", last_name: "Scorpio", email: "hank@globex.example", title: "CEO", company: globex, owner: grace)
Appwork::Crm::Contact.create!(first_name: "Sam", last_name: "Lowry", email: "sam@example.com", owner: ada)

stages = Appwork::Crm::Stage.ordered.index_by(&:name)
rockets = Appwork::Crm::Deal.create!(name: "Rocket skates", amount: 12_000, stage: stages.fetch("Proposal"), contact: wile, company: acme, owner: ada, expected_close_on: 3.weeks.from_now)
Appwork::Crm::Deal.create!(name: "Anvil subscription", amount: 4_800, stage: stages.fetch("Negotiation"), contact: wile, company: acme, owner: ada, expected_close_on: 1.week.from_now)
Appwork::Crm::Deal.create!(name: "Fleet tracking", amount: 30_000, stage: stages.fetch("Qualification"), contact: hank, company: globex, owner: grace)
Appwork::Crm::Deal.create!(name: "Pilot", amount: 2_500, stage: stages.fetch("Won"), contact: hank, company: globex, owner: grace)

Appwork::Crm::Lead.create!(first_name: "Marge", last_name: "Gunderson", email: "marge@brainerd.example", company_name: "Brainerd PD", source: "referral", owner: ada)
Appwork::Crm::Lead.create!(first_name: "Jeff", last_name: "Lebowski", email: "dude@example.com", source: "website", status: :contacted, owner: grace)
Appwork::Crm::Lead.create!(first_name: "Ellen", last_name: "Ripley", company_name: "Weyland-Yutani", source: "event", status: :qualified, owner: ada)

Appwork::Crm::Activity.create!(subject: rockets, kind: :call, body: "Walked through the proposal; wants a discount on volume.", author: ada)
Appwork::Crm::Activity.create!(subject: wile, kind: :email, body: "Sent the spec sheet.", author: ada)

puts "Seeded #{Appwork::Crm::Company.count} companies, #{Appwork::Crm::Contact.count} contacts, " \
     "#{Appwork::Crm::Deal.count} deals, #{Appwork::Crm::Lead.count} leads."
