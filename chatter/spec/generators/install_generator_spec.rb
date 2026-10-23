require "rails_helper"
require "rails/generators"
require "generators/appwork/chatter/install/install_generator"

RSpec.describe Appwork::Chatter::Generators::InstallGenerator do
  let(:root) { Pathname.new(Dir.mktmpdir) }
  let(:routes) { root.join("config/routes.rb") }
  let(:tailwind) { root.join("app/assets/tailwind/application.css") }

  attr_accessor :generated

  before do
    routes.dirname.mkpath
    routes.write("Rails.application.routes.draw do\nend\n")
    # ruby_ui:component writes into Rails.root (the dummy); here it makes the folders
    # (no_commands: Thor would take the stubbed method for a command)
    generated = self.generated = []
    described_class.no_commands do
      allow_any_instance_of(described_class).to receive(:generate_ruby_ui_components) do |_generator, names|
        generated << names
        names.each { |name| root.join("app/components/ruby_ui", name.underscore).mkpath }
      end
    end
  end

  after { FileUtils.rm_rf(root) }

  def run_generator
    out = StringIO.new
    original = $stdout
    $stdout = out
    described_class.start([], destination_root: root.to_s)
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

  it "is namespaced appwork:chatter:install" do
    expect(described_class.namespace).to eq("appwork:chatter:install")
  end

  it "mounts the engine at /chatter and writes the seams' initializer, commented" do
    output = run_generator

    expect(routes.read).to include(%(mount Appwork::Chatter::Engine => "/chatter"))
    initializer = root.join("config/initializers/appwork_chatter.rb").read
    expect(initializer).to include("# Appwork::Chatter.current_participant", "# Appwork::Chatter.participant_candidates", "Appwork::Chatter::Participant")
    expect(output).to include("mounted at /chatter", "Who chats", "partitia:support:install", "partitia:ui:install")
  end

  it "adds chatter's Tailwind sources after @import \"tailwindcss\", and only the missing RubyUI components" do
    partitia_ui_installed
    %w[badge button card input link typography].each { |dir| root.join("app/components/ruby_ui", dir).mkpath }

    output = run_generator

    expect(generated).to eq([ [ "NativeSelect" ] ])
    css = tailwind.read
    expect(css).to start_with(%(@import "tailwindcss";\n))
    expect(css).to include(%(@import "../builds/tailwind/appwork_chatter";), %(@import "../builds/tailwind/partitia_ui";))
    expect(output).not_to include("partitia:ui:install", "Tailwind:")
  end

  it "does not point at partitia:support:install once database.yml reads the registry" do
    root.join("config/database.yml").write("default:\n  migrations_paths: <%= Partitia::Support.migrations_paths[:primary] %>\n")
    expect(run_generator).not_to include("partitia:support:install")
  end

  it "says Who chats is done once the app sets participant_candidates" do
    run_generator
    root.join("config/initializers/appwork_chatter.rb").open("a") { |f| f.puts "Appwork::Chatter.participant_candidates = -> { [] }" }

    expect(run_generator).not_to include("Who chats")
  end

  it "says live delivery needs turbo-rails when the app has none" do
    root.join("Gemfile.lock").write("GEM\n  specs:\n    rails (8.1.4)\n")
    expect(run_generator).to include("turbo-rails")

    root.join("Gemfile.lock").write("GEM\n  specs:\n    turbo-rails (2.0.23)\n")
    expect(run_generator).not_to include("turbo-rails")
  end

  it "is safe to re-run: a second run changes nothing" do
    partitia_ui_installed
    run_generator
    before = tree

    run_generator

    expect(tree).to eq(before)
    expect(routes.read.scan("mount Appwork::Chatter::Engine").size).to eq(1)
    expect(generated.size).to eq(1)
  end

  it "keeps an initializer the app has edited" do
    root.join("config/initializers").mkpath
    root.join("config/initializers/appwork_chatter.rb").write("# mine\n")

    run_generator

    expect(root.join("config/initializers/appwork_chatter.rb").read).to eq("# mine\n")
  end
end
