require "test_helper"

class Appwork::Crm::TaskTest < ActiveSupport::TestCase
  setup do
    @yann = create(:person, name: "Yann")
    @zaki = create(:person, name: "Zaki")
    @today = Date.new(2026, 12, 15)
  end

  test "needs a title; stands alone or is about a lead, contact, company or deal" do
    refute_predicate Appwork::Crm::Task.new(title: ""), :valid?
    assert_predicate create(:appwork_crm_task, subject: nil), :persisted?
    %i[appwork_crm_lead appwork_crm_contact appwork_crm_company appwork_crm_deal].each do |factory|
      assert_predicate create(:appwork_crm_task, subject: create(factory)), :persisted?
    end
    refute_predicate Appwork::Crm::Task.new(title: "x", subject: @yann), :valid?
  end

  test "is for the request's actor unless given someone, and starts as todo" do
    task = Appwork::Crm::Current.set(actor: @yann) { create(:appwork_crm_task) }

    assert_attributes task, assignee: @yann, creator: @yann, status: "todo"

    assert_equal @zaki, Appwork::Crm::Current.set(actor: @yann) { create(:appwork_crm_task, assignee: @zaki) }.assignee
  end

  test "refuses a status it does not have" do
    refute_predicate Appwork::Crm::Task.new(title: "x", status: "someday"), :valid?
  end

  test "stamps completed_at when done, keeps it while done, and clears it when reopened" do
    task = create(:appwork_crm_task)

    assert_nil task.completed_at

    task.in_progress!

    assert_nil task.completed_at

    task.done!
    stamped = task.completed_at

    assert_predicate stamped, :present?
    task.update!(title: "Renamed")

    assert_equal stamped, task.completed_at

    task.todo!

    assert_nil task.completed_at
  end

  test "goes with the record it is about" do
    deal = create(:appwork_crm_deal)
    create(:appwork_crm_task, subject: deal)

    assert_difference -> { Appwork::Crm::Task.count }, -1 do
      deal.destroy!
    end
  end

  test "scopes sort open tasks by when they are due, against the day given" do
    late = create(:appwork_crm_task, due_on: @today - 1, assignee: @yann)
    now = create(:appwork_crm_task, due_on: @today, assignee: @yann)
    soon = create(:appwork_crm_task, due_on: @today + 3, assignee: @yann)
    whenever = create(:appwork_crm_task, due_on: nil, assignee: @yann)
    finished = create(:appwork_crm_task, due_on: @today - 5, status: :done, assignee: @yann)
    theirs = create(:appwork_crm_task, due_on: @today - 1, assignee: @zaki)

    assert_same_elements [ late, now, soon, whenever, theirs ], Appwork::Crm::Task.open
    assert_same_elements [ late, theirs ], Appwork::Crm::Task.overdue(@today)
    assert_equal [ now ], Appwork::Crm::Task.due_today(@today).to_a
    assert_equal [ soon ], Appwork::Crm::Task.upcoming(@today).to_a
    assert_equal [ whenever ], Appwork::Crm::Task.undated.to_a
    assert_equal [ late, now, soon, whenever ], Appwork::Crm::Task.assigned_to(@yann).open.by_due.to_a
    assert_equal [ finished ], Appwork::Crm::Task.recently_completed.to_a
  end

  test "announces created, then completed (ids only, never the title or notes)" do
    deal = create(:appwork_crm_deal)
    task = nil
    heard = crm_events do
      Appwork::Crm::Current.set(actor: @yann) do
        task = create(:appwork_crm_task, title: "Send the contract", notes: "secret terms", subject: deal)
        task.update!(status: :done)
      end
    end

    assert_equal %w[crm.task.created crm.task.updated crm.task.completed], heard.map(&:first)
    assert_equal(
      { id: task.id, actor: @yann.to_gid_param, subject_type: "Appwork::Crm::Deal", subject_id: deal.id, assignee: @yann.to_gid_param },
      heard.to_h["crm.task.completed"]
    )
    assert_same_elements %w[status completed_at], heard.to_h["crm.task.updated"][:changed]
    values = heard.flat_map { |_, payload| payload.values }.join
    %w[contract secret].each { refute_includes values, it }
  end

  test "announces completed only on becoming done, also when made done" do
    task = create(:appwork_crm_task, status: :done)
    heard = crm_events do
      task.update!(title: "Still done")
      task.todo!
      task.done!
    end

    assert_equal 1, heard.map(&:first).count("crm.task.completed")
    assert_event_reported("crm.task.completed") { create(:appwork_crm_task, status: :done) }
  end
end
