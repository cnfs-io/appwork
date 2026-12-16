require "test_helper"

class Appwork::GtdTest < ActiveSupport::TestCase
  Controller = Struct.new(:current_user)
  View = Struct.new(:controller)

  teardown { Appwork::Gtd.reset! }

  test "takes the owner from the host controller's current_user by default, or from the seam" do
    assert_equal :ada, Appwork::Gtd.owner_for(View.new(Controller.new(:ada)))
    assert_nil Appwork::Gtd.owner_for(Object.new)

    Appwork::Gtd.current_owner = ->(_controller) { :bob }

    assert_equal :bob, Appwork::Gtd.owner_for(Controller.new(:ada))
  end

  test "registers GTD in the shell's main menu, for signed-in users only" do
    item = Partitia::Support.navigation.items(:main, context: :default).find { |i| i.id == :gtd }

    assert_equal "appwork_gtd.navigation.gtd", item.label
    assert_equal "list", item.icon
    assert item.visible?(View.new(Controller.new(:ada)))
    refute item.visible?(View.new(Controller.new(nil)))
  end

  test "reads its settings from APPWORK_GTD_*" do
    ENV["APPWORK_GTD_REVIEW_INTERVAL_DAYS"] = "14"
    Appwork::Gtd::Config.reset_instance!

    assert_equal 14, Appwork::Gtd.config.review_interval_days
  ensure
    ENV.delete("APPWORK_GTD_REVIEW_INTERVAL_DAYS")
  end
end
