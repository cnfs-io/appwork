require "test_helper"

class Appwork::Crm::DealBoardTest < ActiveSupport::TestCase
  setup do
    @now = Time.zone.local(2026, 12, 15, 10)
    @yann = create(:person, name: "Yann")
    @zaki = create(:person, name: "Zaki")
  end

  def column(board, name) = board.columns.find { |c| c.stage.name == name }

  test "has a column per stage in position order, with the count and amount of its deals" do
    create(:appwork_crm_deal, name: "Basic — March", stage: stage(:proposal), amount: 600)
    create(:appwork_crm_deal, name: "Advanced Course", stage: stage(:proposal), amount: 1800)
    stage(:negotiation).move!(:up)

    board = Appwork::Crm::DealBoard.new(now: @now)

    assert_equal %w[Qualification Negotiation Proposal Won Lost], board.columns.map { |c| c.stage.name }
    assert_attributes column(board, "Proposal"), count: 2, amount: 2400, older: 0
    assert_attributes column(board, "Qualification"), count: 0, amount: 0, deals: []
  end

  test "keeps closing stages to deals closed in the window, counting the older ones" do
    create(:appwork_crm_deal, name: "Leadership Program", stage: stage(:won), amount: 3000, closed_at: @now - 29.days)
    create(:appwork_crm_deal, name: "Basic — June", stage: stage(:won), amount: 600, closed_at: @now - 31.days)

    won = column(Appwork::Crm::DealBoard.new(now: @now), "Won")

    assert_equal [ "Leadership Program" ], won.deals.map(&:name)
    assert_attributes won, count: 1, amount: 3000, older: 1
    assert_predicate won, :windowed?
  end

  test "keeps to one owner's deals when given one" do
    create(:appwork_crm_deal, name: "Basic — March", owner: @yann)
    create(:appwork_crm_deal, name: "Basic — April", owner: @zaki)
    create(:appwork_crm_deal, name: "Basic — May", owner: @zaki, stage: stage(:won), closed_at: @now - 90.days)

    board = Appwork::Crm::DealBoard.new(owner: @yann, now: @now)

    assert_equal [ "Basic — March" ], column(board, "Qualification").deals.map(&:name)
    assert_equal 0, column(board, "Won").older
  end

  test "knows which shown deals have overdue open tasks" do
    late = create(:appwork_crm_deal, name: "Advanced Course")
    fine = create(:appwork_crm_deal, name: "Basic — March")
    create(:appwork_crm_task, subject: late, due_on: @now.to_date - 1)
    create(:appwork_crm_task, subject: fine, due_on: @now.to_date - 1, status: :done)
    create(:appwork_crm_task, subject: fine, due_on: @now.to_date)

    assert_equal Set[late.id], Appwork::Crm::DealBoard.new(now: @now).overdue_task_deal_ids
  end
end
