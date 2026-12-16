require "test_helper"

class Appwork::Gtd::NextActionsTest < ActiveSupport::TestCase
  setup { @ada = create(:person) }

  test "groups the owner's next actions by context in order, those without one last" do
    home = create(:appwork_gtd_context, owner: @ada, name: "@home", position: 2)
    calls = create(:appwork_gtd_context, owner: @ada, name: "@calls", position: 1)
    create(:appwork_gtd_action, owner: @ada, status: :next, context: home, title: "Tap")
    create(:appwork_gtd_action, owner: @ada, status: :next, context: calls, title: "Bank")
    create(:appwork_gtd_action, owner: @ada, status: :next, title: "Think")
    create(:appwork_gtd_action, owner: @ada, status: :waiting, context: home)
    create(:appwork_gtd_action, status: :next) # someone else's

    groups = Appwork::Gtd::NextActions.new(@ada).groups

    assert_equal [ "@calls", "@home", nil ], groups.map { |g| g.context&.name }
    assert_equal [ [ "Bank" ], [ "Tap" ], [ "Think" ] ], groups.map { |g| g.actions.map(&:title) }
  end

  test "shows one context when asked" do
    home = create(:appwork_gtd_context, owner: @ada)
    create(:appwork_gtd_action, owner: @ada, status: :next, context: home)
    create(:appwork_gtd_action, owner: @ada, status: :next)

    assert_equal [ home ], Appwork::Gtd::NextActions.new(@ada, context_id: home.id).groups.map(&:context)
  end
end
