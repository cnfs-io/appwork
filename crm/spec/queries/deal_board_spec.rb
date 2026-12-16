require "rails_helper"

RSpec.describe Appwork::Crm::DealBoard do
  let(:now) { Time.zone.local(2026, 12, 15, 10) }
  let(:yann) { create(:person, name: "Yann") }
  let(:zaki) { create(:person, name: "Zaki") }

  def column(board, name) = board.columns.find { |c| c.stage.name == name }

  it "has a column per stage in position order, with the count and amount of its deals" do
    create(:appwork_crm_deal, name: "Basic — March", stage: stage(:proposal), amount: 600)
    create(:appwork_crm_deal, name: "Advanced Course", stage: stage(:proposal), amount: 1800)
    stage(:negotiation).move!(:up)

    board = described_class.new(now: now)

    expect(board.columns.map { |c| c.stage.name }).to eq(%w[Qualification Negotiation Proposal Won Lost])
    expect(column(board, "Proposal")).to have_attributes(count: 2, amount: 2400, older: 0)
    expect(column(board, "Qualification")).to have_attributes(count: 0, amount: 0, deals: [])
  end

  it "keeps closing stages to deals closed in the window, counting the older ones" do
    create(:appwork_crm_deal, name: "Leadership Program", stage: stage(:won), amount: 3000, closed_at: now - 29.days)
    create(:appwork_crm_deal, name: "Basic — June", stage: stage(:won), amount: 600, closed_at: now - 31.days)

    won = column(described_class.new(now: now), "Won")

    expect(won.deals.map(&:name)).to eq([ "Leadership Program" ])
    expect(won).to have_attributes(count: 1, amount: 3000, older: 1)
    expect(won).to be_windowed
  end

  it "keeps to one owner's deals when given one" do
    create(:appwork_crm_deal, name: "Basic — March", owner: yann)
    create(:appwork_crm_deal, name: "Basic — April", owner: zaki)
    create(:appwork_crm_deal, name: "Basic — May", owner: zaki, stage: stage(:won), closed_at: now - 90.days)

    board = described_class.new(owner: yann, now: now)

    expect(column(board, "Qualification").deals.map(&:name)).to eq([ "Basic — March" ])
    expect(column(board, "Won").older).to eq(0)
  end

  it "knows which shown deals have overdue open tasks" do
    late = create(:appwork_crm_deal, name: "Advanced Course")
    fine = create(:appwork_crm_deal, name: "Basic — March")
    create(:appwork_crm_task, subject: late, due_on: now.to_date - 1)
    create(:appwork_crm_task, subject: fine, due_on: now.to_date - 1, status: :done)
    create(:appwork_crm_task, subject: fine, due_on: now.to_date)

    expect(described_class.new(now: now).overdue_task_deal_ids).to eq(Set[late.id])
  end
end
