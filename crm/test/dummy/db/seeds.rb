# A small book of business, so every screen has something on it. Re-runnable.
#
# A training center (LGAT): prospects come in as leads and enrol in Basic Training; its
# graduates go on to the Advanced Course, then the Leadership Program, with optional courses
# alongside. The office staff own the deals for their program: Yann Basic Training, Zaki the
# Advanced Course, Sox the Leadership Program; Beth is their manager. Prices: Basic Training
# $1,200, the Advanced Course $2,000, the Leadership Program $900.
yann, zaki, sox, _beth = %w[Yann Zaki Sox Beth].map { |name| Person.find_or_create_by!(name: name) }

# The default pipeline (what bin/rails appwork:crm:seed_stages makes), when there is none
Appwork::Crm::Stage.seed_defaults!

if Appwork::Crm::Lead.exists?
  puts "Already seeded."
  return
end

crm = Appwork::Crm
# Each record made by its owner (or author), so record pages say who created it
Partitia::Support::Current.actor = yann
stages = crm::Stage.ordered.index_by(&:name)
today = Date.current

# Most participants come on their own; an employer sometimes sponsors one (company mode)
harbourview = crm::Company.create!(name: "Harbourview Logistics", industry: "Logistics", website: "harbourview.example", owner: yann)
meridian = crm::Company.create!(name: "Meridian Health", industry: "Healthcare", website: "meridianhealth.example", owner: sox)

# Students, with Basic Training deals open
alice = crm::Contact.create!(first_name: "Alice", last_name: "Moreau", email: "alice.moreau@example.com", owner: yann)
bob = crm::Contact.create!(first_name: "Bob", last_name: "Lindqvist", email: "bob@harbourview.example", title: "Operations Lead", company: harbourview, owner: yann)
eve = crm::Contact.create!(first_name: "Eve", last_name: "Castillo", email: "eve.castillo@example.com", owner: yann)

# Graduates of Basic Training: candidates for the Advanced Course and the Leadership Program
rob = crm::Contact.create!(first_name: "Rob", last_name: "Hartley", email: "rob.hartley@example.com", owner: zaki)
melissa = crm::Contact.create!(first_name: "Melissa", last_name: "Varga", email: "melissa@meridianhealth.example", title: "Ward Manager", company: meridian, owner: sox)
trent = crm::Contact.create!(first_name: "Trent", last_name: "Obi", email: "trent.obi@example.com", owner: zaki)

deal = lambda do |name, amount, stage, contact, owner, **attrs|
  Partitia::Support::Current.set(actor: owner) do
    crm::Deal.create!(name: name, amount: amount, stage: stages.fetch(stage), contact: contact, owner: owner, **attrs)
  end
end

# Basic Training (Yann)
alice_basic = deal.("Basic Training — January", 1_200, "Proposal", alice, yann, expected_close_on: today + 21)
bob_basic = deal.("Basic Training — January", 1_200, "Negotiation", bob, yann, company: harbourview, expected_close_on: today + 7)
deal.("Basic Training — February", 1_200, "Qualification", eve, yann, expected_close_on: today + 45)
deal.("Basic Training — November", 1_200, "Won", rob, yann, closed_at: 20.days.ago)
deal.("Basic Training — August", 1_200, "Won", trent, yann, closed_at: 110.days.ago)
deal.("Basic Training — March", 1_200, "Won", melissa, yann, company: meridian, closed_at: 270.days.ago)

# Advanced Course (Zaki)
rob_advanced = deal.("Advanced Course", 2_000, "Proposal", rob, zaki, expected_close_on: today + 14)
trent_advanced = deal.("Advanced Course", 2_000, "Lost", trent, zaki, closed_at: 12.days.ago)
deal.("Advanced Course", 2_000, "Won", melissa, zaki, company: meridian, closed_at: 150.days.ago)
deal.("Public Speaking", 400, "Won", trent, zaki, closed_at: 5.days.ago)

# Leadership Program (Sox)
melissa_leadership = deal.("Leadership Program", 900, "Negotiation", melissa, sox, company: meridian, expected_close_on: today - 2)

# Prospects, mostly from graduates' referrals and the guest events
priya = crm::Lead.create!(first_name: "Priya", last_name: "Nair", email: "priya.nair@example.com", source: "referral", status: :contacted,
                          notes: "Referred by Rob Hartley.", owner: yann)
daniel = crm::Lead.create!(first_name: "Daniel", last_name: "Okafor", email: "daniel.okafor@example.com", source: "event", status: :qualified,
                           notes: "Came to the December guest event.", owner: yann)
crm::Lead.create!(first_name: "Sofia", last_name: "Brandt", email: "sofia.brandt@example.com", source: "website", owner: yann)
crm::Lead.create!(first_name: "Hannah", last_name: "Weiss", email: "hannah@harbourview.example", company_name: "Harbourview Logistics",
                  source: "referral", notes: "Bob Lindqvist's colleague.", owner: yann)
crm::Lead.create!(first_name: "Marcus", last_name: "Lee", email: "marcus.lee@example.com", source: "event", status: :disqualified,
                  notes: "Moving abroad before January.", owner: yann)

crm::Activity.create!(subject: alice_basic, kind: :call, body: "Walked through the January dates; she's confirming time off.", occurred_at: 2.hours.ago, author: yann)
crm::Activity.create!(subject: daniel, kind: :meeting, body: "Talked after the guest event; wants the February intake.", occurred_at: 1.day.ago, author: yann)
crm::Activity.create!(subject: rob, kind: :meeting, body: "Graduation chat: keen on the Advanced Course.", occurred_at: 3.days.ago, author: zaki)
crm::Activity.create!(subject: trent_advanced, kind: :note, body: "Can't make this round's dates; revisit for the spring course.", occurred_at: 12.days.ago, author: zaki)
crm::Activity.create!(subject: melissa_leadership, kind: :email, body: "Sent the Leadership Program schedule and payment plan.", occurred_at: 5.hours.ago, author: sox)

crm::Task.create!(title: "Call Priya about the guest event", subject: priya, due_on: today - 1, assignee: yann)
crm::Task.create!(title: "Confirm Alice's January seat", subject: alice_basic, due_on: today, assignee: yann)
crm::Task.create!(title: "Send Bob's invoice to Harbourview", subject: bob_basic, due_on: today + 3, assignee: yann)
crm::Task.create!(title: "Plan the January guest event", assignee: yann)
crm::Task.create!(title: "Send Eve the Basic Training brochure", subject: eve, status: :done, assignee: yann)
crm::Task.create!(title: "Book Rob's Advanced Course interview", subject: rob_advanced, due_on: today + 2, assignee: zaki)
crm::Task.create!(title: "Get Meridian's sign-off on Melissa's payment plan", subject: melissa_leadership, due_on: today, assignee: sox)

Partitia::Support::Current.reset

puts "Seeded #{crm::Company.count} companies, #{crm::Contact.count} contacts, " \
     "#{crm::Deal.count} deals, #{crm::Lead.count} leads, #{crm::Task.count} tasks."
