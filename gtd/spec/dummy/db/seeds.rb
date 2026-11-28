# Two people, each with their own GTD, so every list has something on it. Re-runnable.
ada, grace = %w[Ada Grace].map { |name| Person.find_or_create_by!(name: name) }

if Appwork::Gtd::Action.exists?
  puts "Already seeded."
  return
end

home, computer, calls, errands = %w[@home @computer @calls @errands].each_with_index.map do |name, i|
  Appwork::Gtd::Context.create!(name: name, position: i, owner: ada)
end

site = Appwork::Gtd::Project.create!(name: "Launch the new website", outcome: "The site is live and the old one redirects.", owner: ada)
taxes = Appwork::Gtd::Project.create!(name: "File the taxes", outcome: "Return filed, receipt saved.", owner: ada)
Appwork::Gtd::Project.create!(name: "Learn to sail", status: :someday, owner: ada)

action = ->(attrs) { Appwork::Gtd::Action.create!(owner: ada, **attrs) }
action.(title: "Draft the homepage copy", status: :next, context: computer, project: site, due_on: 3.days.from_now)
action.(title: "Pick a hero image", status: :next, context: computer, project: site)
action.(title: "Call the bank about the mortgage letter", status: :next, context: calls, due_on: 1.day.ago)
action.(title: "Buy light bulbs", status: :next, context: errands)
action.(title: "Fix the dripping tap", status: :next, context: home, start_on: 5.days.from_now)
action.(title: "Quote for the hosting move", status: :waiting, waiting_for: "Hosting Co.", project: site).update_column(:waiting_since, 10.days.ago)
action.(title: "Write a novel", status: :someday)
action.(title: "Renew the passport", status: :done)
action.(title: "Idea: newsletter for clients")
action.(title: "Receipts from the conference")

Appwork::Gtd::Action.create!(title: "Grace's own inbox item", owner: grace)

puts "Seeded #{Appwork::Gtd::Action.count} actions, #{Appwork::Gtd::Project.count} projects, " \
     "#{Appwork::Gtd::Context.count} contexts (taxes is stalled: #{taxes.stalled?})."
