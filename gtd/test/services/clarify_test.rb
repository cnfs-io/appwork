require "test_helper"

class Appwork::Gtd::ClarifyTest < ActiveSupport::TestCase
  setup do
    @ada = create(:person)
    @item = create(:appwork_gtd_action, owner: @ada, title: "Website", notes: "It is live")
  end

  def clarify(**params) = Appwork::Gtd::Clarify.call(action: @item, **params)

  test "makes a next action, in a context and project, deferred and due" do
    context = create(:appwork_gtd_context, owner: @ada)
    project = create(:appwork_gtd_project, owner: @ada)

    result = clarify(as: "next", context_id: context.id, project_id: project.id, start_on: "2030-01-02", due_on: "2030-01-09")

    assert_predicate result, :success?
    @item.reload

    assert_equal [ "next", context, project, Date.new(2030, 1, 2), Date.new(2030, 1, 9) ],
                 [ @item.status, @item.context, @item.project, @item.start_on, @item.due_on ]
  end

  test "makes a waiting-for, and needs to know whom for" do
    refute_predicate clarify(as: "waiting", waiting_for: ""), :success?

    assert_predicate clarify(as: "waiting", waiting_for: "Bob"), :success?
    assert_equal [ "waiting", "Bob" ], [ @item.reload.status, @item.waiting_for ]
  end

  test "keeps only what the outcome uses" do
    clarify(as: "someday", start_on: "2030-01-02", waiting_for: "Bob")

    assert_equal [ "someday", nil, nil ], [ @item.reload.status, @item.start_on, @item.waiting_for ]
  end

  test "makes a project, its notes the outcome, with the item its first next action" do
    context = create(:appwork_gtd_context, owner: @ada)
    @item.update!(context: context, due_on: Date.new(2030, 1, 9))

    project = clarify(as: "project").record

    assert_equal [ "Website", "It is live", @ada, "active" ], [ project.name, project.outcome, project.owner, project.status ]
    @item.reload

    assert_equal [ "next", project, context, Date.new(2030, 1, 9) ], [ @item.status, @item.project, @item.context, @item.due_on ]
    refute_predicate project, :stalled?
  end

  test "trashes it, or marks it done" do
    clarify(as: "done")

    assert_predicate @item.reload, :done?

    clarify(as: "trash")

    refute Appwork::Gtd::Action.exists?(@item.id)
  end

  test "refuses an unknown outcome, or another owner's project" do
    refute_predicate clarify(as: "frobnicate"), :success?
    refute_predicate clarify(as: "next", project_id: create(:appwork_gtd_project).id), :success?
    assert_predicate @item.reload, :inbox?
  end

  test "makes no project when the item can't become its next action" do
    @item.define_singleton_method(:update!) { |*| raise ActiveRecord::RecordNotSaved.new("vetoed", self) }

    result = clarify(as: "project")

    refute_predicate result, :success?
    assert_equal 0, Appwork::Gtd::Project.count
  end

  test "fails trashing it when a host refuses the delete" do
    @item.define_singleton_method(:destroy!) { raise ActiveRecord::RecordNotDestroyed.new("vetoed", self) }

    refute_predicate clarify(as: "trash"), :success?
    assert Appwork::Gtd::Action.exists?(@item.id)
  end
end
