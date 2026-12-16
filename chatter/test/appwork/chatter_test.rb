require "test_helper"

class Appwork::ChatterTest < ActiveSupport::TestCase
  Controller = Struct.new(:current_user)
  View = Struct.new(:controller)

  teardown { Appwork::Chatter.current_participant = nil }

  test "keeps partitia-support's engine contract; its family, Appwork, comes from the engine" do
    assert_includes Partitia::Support.engines, Appwork::Chatter::Engine
    assert_includes Partitia::Support.component_namespaces, "Appwork"
    assert_equal "appwork_chatter", Partitia::Support.component_tag("Appwork::Chatter::Anything")
    assert_includes Partitia::Support.migrations_paths.values.flatten, Appwork::Chatter::Engine.root.join("db/migrate").to_s
    assert_equal [ Appwork::Chatter::Engine.root.join("test/factories").to_s ], Partitia::Support.factory_paths(Appwork::Chatter::Engine)
  end

  test "takes the participant from the host controller's current_user by default" do
    assert_equal :ada, Appwork::Chatter.participant_for(Controller.new(:ada))
    assert_equal :ada, Appwork::Chatter.participant_for(View.new(Controller.new(:ada))) # a view: its controller
    assert_nil Appwork::Chatter.participant_for(Object.new)
  end

  test "takes the participant from the current_participant seam when set" do
    Appwork::Chatter.current_participant = ->(_controller) { :bob }

    assert_equal :bob, Appwork::Chatter.participant_for(Controller.new(:ada))
  end

  test "offers no candidates until the host says whom" do
    assert_empty Appwork::Chatter.participant_candidates.call
  end

  test "registers Messages in the shell's main menu, for participants only" do
    item = Partitia::Support.navigation.items(:main, context: :default).find { |i| i.id == :messages }

    assert_equal "appwork_chatter.navigation.messages", item.label
    assert_equal "message", item.icon
    assert_equal %i[default tenant], item.contexts
    assert item.visible?(View.new(Controller.new(:ada)))
    refute item.visible?(View.new(Controller.new(nil)))
  end
end
