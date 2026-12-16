require "test_helper"
require "rails/generators"
require "generators/appwork/crm/install/install_generator"

class Appwork::Crm::Generators::InstallGeneratorTest < ActiveSupport::TestCase
  # The generator, recording the RubyUI components it asks ruby_ui:component for: that
  # writes into Rails.root (the dummy), so here it only makes their folders
  class Recording < Appwork::Crm::Generators::InstallGenerator
    source_root Appwork::Crm::Generators::InstallGenerator.source_root

    class << self
      attr_accessor :generated
    end

    no_commands do
      def generate_ruby_ui_components(names, **)
        self.class.generated << names
        names.each { |name| FileUtils.mkdir_p(File.join(destination_root, "app/components/ruby_ui", name.underscore)) }
      end
    end
  end

  setup do
    @root = Pathname.new(Dir.mktmpdir)
    @routes = @root.join("config/routes.rb")
    @tailwind = @root.join("app/assets/tailwind/application.css")
    @routes.dirname.mkpath
    @routes.write("Rails.application.routes.draw do\nend\n")
    Recording.generated = []
  end

  teardown { FileUtils.rm_rf(@root) }

  def generated = Recording.generated

  def run_generator
    out = StringIO.new
    original = $stdout
    $stdout = out
    Recording.start([], destination_root: @root.to_s)
    out.string
  ensure
    $stdout = original
  end

  def tree = Dir.glob("**/*", base: @root).sort.to_h { |f| [ f, @root.join(f).file? ? @root.join(f).read : :dir ] }

  # What partitia:ui:install leaves: RubyUI set up, Tailwind with partitia-ui's sources
  def partitia_ui_installed
    @root.join("config/initializers").mkpath
    @root.join("config/initializers/ruby_ui.rb").write("module RubyUI\nend\n")
    @tailwind.dirname.mkpath
    @tailwind.write(%(@import "tailwindcss";\n\n@import "../builds/tailwind/partitia_ui";\n))
  end

  test "is namespaced appwork:crm:install" do
    assert_equal "appwork:crm:install", Appwork::Crm::Generators::InstallGenerator.namespace
  end

  test "mounts the engine at /crm and writes the seams' initializer, commented" do
    output = run_generator

    assert_includes @routes.read, %(mount Appwork::Crm::Engine => "/crm")
    initializer = @root.join("config/initializers/appwork_crm.rb").read
    [ "Partitia::Support.current_actor", "# Appwork::Crm.owner_candidates", "APPWORK_CRM_MODE" ].each { assert_includes initializer, it }
    [ "mounted at /crm", "appwork:crm:seed_stages", "Who works the CRM", "partitia:support:install", "partitia:ui:install" ].each { assert_includes output, it }
  end

  test "adds crm's Tailwind sources after @import \"tailwindcss\", and only the missing RubyUI components" do
    partitia_ui_installed
    %w[badge button card input link typography].each { |dir| @root.join("app/components/ruby_ui", dir).mkpath }

    output = run_generator

    assert_equal [ %w[Alert NativeSelect Table Textarea] ], generated
    css = @tailwind.read

    assert css.start_with?(%(@import "tailwindcss";\n)), css
    [ %(@import "../builds/tailwind/appwork_crm";), %(@import "../builds/tailwind/partitia_ui";) ].each { assert_includes css, it }
    [ "partitia:ui:install", "Tailwind:" ].each { refute_includes output, it }
  end

  test "does not point at partitia:support:install once database.yml reads the registry" do
    @root.join("config/database.yml").write("default:\n  migrations_paths: <%= Partitia::Support.migrations_paths_yaml(:primary) %>\n")

    refute_includes run_generator, "partitia:support:install"
  end

  test "says Who works the CRM is done once the app sets owner_candidates" do
    run_generator
    @root.join("config/initializers/appwork_crm.rb").open("a") { |f| f.puts "Appwork::Crm.owner_candidates = -> { [] }" }

    refute_includes run_generator, "Who works the CRM"
  end

  test "is safe to re-run: a second run changes nothing" do
    partitia_ui_installed
    run_generator
    before = tree

    run_generator

    assert_equal before, tree
    assert_equal 1, @routes.read.scan("mount Appwork::Crm::Engine").size
    assert_equal 1, generated.size
  end

  test "keeps an initializer the app has edited" do
    @root.join("config/initializers").mkpath
    @root.join("config/initializers/appwork_crm.rb").write("# mine\n")

    run_generator

    assert_equal "# mine\n", @root.join("config/initializers/appwork_crm.rb").read
  end
end
