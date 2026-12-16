require "test_helper"

class Appwork::CrmTest < ActiveSupport::TestCase
  Controller = Struct.new(:current_user)
  View = Struct.new(:controller)

  teardown { Appwork::Crm.current_owner = nil }

  test "a model's and a controller's logger answer as a Logger (partitia-support's TaggedLogger forwards)" do
    [ Appwork::Crm::Deal.logger, Appwork::Crm::ApplicationController.new.logger ].each do |logger|
      assert_kind_of Integer, logger.level
      assert logger.add(Logger::INFO, "added")
      assert_equal :ok, logger.silence { :ok }
      assert_equal :ok, logger.tagged("x") { :ok }
      assert_respond_to logger, :formatter
    end
  end

  test "keeps partitia-support's engine contract; its family, Appwork, comes from the engine" do
    assert_includes Partitia::Support.engines, Appwork::Crm::Engine
    assert_includes Partitia::Support.component_namespaces, "Appwork"
    assert_equal "appwork_crm", Partitia::Support.component_tag("Appwork::Crm::Anything")
    assert_includes Partitia::Support.migrations_paths.values.flatten, Appwork::Crm::Engine.root.join("db/migrate").to_s
    assert_equal [ Appwork::Crm::Engine.root.join("test/factories").to_s ], Partitia::Support.factory_paths(Appwork::Crm::Engine)
  end

  test "takes the owner from the host controller's current_user by default" do
    assert_equal :yann, Appwork::Crm.owner_for(Controller.new(:yann))
    assert_equal :yann, Appwork::Crm.owner_for(View.new(Controller.new(:yann)))
    assert_nil Appwork::Crm.owner_for(Object.new)
  end

  test "takes the owner from the current_owner seam when set" do
    Appwork::Crm.current_owner = ->(_controller) { :bob }

    assert_equal :bob, Appwork::Crm.owner_for(Controller.new(:yann))
  end

  test "labels any host model by name, else email" do
    assert_equal "Yann", Appwork::Crm.owner_label(Person.new(name: "Yann"))
    assert_equal "a@b.c", Appwork::Crm.owner_label(Struct.new(:email).new("a@b.c"))
    assert_nil Appwork::Crm.owner_label(nil)
  end

  test "registers CRM in the shell's main menu, for signed-in users only" do
    item = Partitia::Support.navigation.items(:main, context: :default).find { |i| i.id == :crm }

    assert_attributes item, label: "appwork_crm.navigation.crm", icon: "users"
    assert_same true, item.visible?(View.new(Controller.new(:yann)))
    assert_same false, item.visible?(View.new(Controller.new(nil)))
  end

  test "mode is company by default" do
    assert_equal "company", Appwork::Crm.config.mode
    assert_predicate Appwork::Crm, :companies?
  end

  test "mode is individual from APPWORK_CRM_MODE" do
    with_mode("individual") { refute_predicate Appwork::Crm, :companies? }
  end

  test "mode refuses anything else" do
    error = assert_raises(Anyway::Config::ValidationError) { with_mode("galactic") { Appwork::Crm.config } }
    assert_match(/mode must be one of/, error.message)
  end
end
