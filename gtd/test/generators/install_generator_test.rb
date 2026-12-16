require "test_helper"
require "rails/generators"
require "generators/appwork/gtd/install/install_generator"

class Appwork::Gtd::InstallGeneratorTest < ActiveSupport::TestCase
  Generator = Appwork::Gtd::Generators::InstallGenerator

  # ruby_ui:component writes into Rails.root (the dummy); here a test's hook makes the folders
  module StubRubyUiComponents
    singleton_class.attr_accessor :hook

    private

    def generate_ruby_ui_components(names, **) = StubRubyUiComponents.hook ? StubRubyUiComponents.hook.call(names) : super
  end
  Generator.prepend(StubRubyUiComponents)

  attr_reader :root, :routes, :tailwind, :generated

  setup do
    @root = Pathname.new(Dir.mktmpdir)
    @routes = root.join("config/routes.rb")
    @tailwind = root.join("app/assets/tailwind/application.css")
    routes.dirname.mkpath
    routes.write("Rails.application.routes.draw do\nend\n")
    @generated = generated = []
    StubRubyUiComponents.hook = lambda do |names|
      generated << names
      names.each { |name| root.join("app/components/ruby_ui", name.underscore).mkpath }
    end
  end

  teardown do
    StubRubyUiComponents.hook = nil
    FileUtils.rm_rf(root)
  end

  def run_generator
    out = StringIO.new
    original = $stdout
    $stdout = out
    Generator.start([], destination_root: root.to_s)
    out.string
  ensure
    $stdout = original
  end

  def tree = Dir.glob("**/*", base: root).sort.to_h { |f| [ f, root.join(f).file? ? root.join(f).read : :dir ] }

  # What partitia:ui:install leaves: RubyUI set up, Tailwind with partitia-ui's sources
  def partitia_ui_installed
    root.join("config/initializers").mkpath
    root.join("config/initializers/ruby_ui.rb").write("module RubyUI\nend\n")
    tailwind.dirname.mkpath
    tailwind.write(%(@import "tailwindcss";\n\n@import "../builds/tailwind/partitia_ui";\n))
  end

  def assert_includes_all(text, *parts) = parts.each { |part| assert_includes text, part }

  def refute_includes_any(text, *parts) = parts.each { |part| refute_includes text, part }

  test "is namespaced appwork:gtd:install" do
    assert_equal "appwork:gtd:install", Generator.namespace
  end

  test "mounts the engine at /gtd and writes the seams' initializer, commented" do
    output = run_generator

    assert_includes routes.read, %(mount Appwork::Gtd::Engine => "/gtd")
    initializer = root.join("config/initializers/appwork_gtd.rb").read

    assert_includes_all initializer, "Partitia::Support.current_actor", "Appwork::Gtd::ApplicationController.actor_seam", "APPWORK_GTD_REVIEW_INTERVAL_DAYS"
    assert_includes_all output, "mounted at /gtd", "Who acts", "partitia:support:install", "partitia:ui:install"
  end

  test "adds gtd's Tailwind sources after @import \"tailwindcss\", and only the missing RubyUI components" do
    partitia_ui_installed
    %w[badge button card input link typography].each { |dir| root.join("app/components/ruby_ui", dir).mkpath }

    output = run_generator

    assert_equal [ %w[Alert NativeSelect Textarea] ], generated
    css = tailwind.read

    assert css.start_with?(%(@import "tailwindcss";\n)), css
    assert_includes_all css, %(@import "../builds/tailwind/appwork_gtd";), %(@import "../builds/tailwind/partitia_ui";)
    refute_includes_any output, "partitia:ui:install", "Tailwind:"
  end

  test "does not point at partitia:support:install once database.yml reads the registry" do
    root.join("config/database.yml").write("default:\n  migrations_paths: <%= Partitia::Support.migrations_paths_yaml(:primary) %>\n")

    refute_includes run_generator, "partitia:support:install"
  end

  test "says who acts is done once the app sets partitia-support's current_actor" do
    run_generator
    root.join("config/initializers/partitia_support.rb").write("Partitia::Support.current_actor = ->(_c) { nil }\n")

    refute_includes run_generator, "Who acts"
  end

  test "asks for the sign-in link with partitia-cognito, until the app sets sign_in_path" do
    root.join("Gemfile.lock").write("GEM\n  specs:\n    partitia-cognito (0.1.0)\n")

    assert_includes_all run_generator, "Sign-in link", "partitia_cognito.login_path"

    root.join("config/initializers/partitia_support.rb").write("Partitia::Support.sign_in_path = ->(_c) { \"/auth/login\" }\n")

    refute_includes run_generator, "Sign-in link"
  end

  test "does not ask for a sign-in link without partitia-cognito" do
    refute_includes run_generator, "Sign-in link"
  end

  test "is safe to re-run: a second run changes nothing" do
    partitia_ui_installed
    run_generator
    before = tree

    run_generator

    assert_equal before, tree
    assert_equal 1, routes.read.scan("mount Appwork::Gtd::Engine").size
    assert_equal 1, generated.size
  end

  test "keeps an initializer the app has edited" do
    root.join("config/initializers").mkpath
    root.join("config/initializers/appwork_gtd.rb").write("# mine\n")

    run_generator

    assert_equal "# mine\n", root.join("config/initializers/appwork_gtd.rb").read
  end
end
