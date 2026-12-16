require_relative "lib/appwork/gtd/version"

Gem::Specification.new do |spec|
  spec.name        = "appwork-gtd"
  spec.version     = File.read(File.expand_path("../VERSION", File.realpath(__dir__))).strip # the repo's, lockstep (realpath: gem-local links)
  spec.authors     = [ "Robert Roach" ]
  spec.email       = [ "rjayroach@gmail.com" ]
  spec.homepage    = "https://github.com/cnfs-io/appwork"
  spec.summary     = "Getting Things Done: capture, clarify, next actions by context, projects, weekly review."
  spec.description = "appwork's GTD engine: database-backed actions, projects and contexts per owner, " \
                     "Phlex screens on partitia-ui (ADR 0008), the host's users through seams."
  spec.license     = "MIT"
  spec.required_ruby_version = ">= 3.4"

  # Never rubygems.org: the private gem server cnfs release pushes to (cnfs gems; --to sets it)
  spec.metadata["allowed_push_host"] = ENV.fetch("CNFS_GEMS_PUSH_HOST", "http://localhost:9292/private")

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "https://github.com/cnfs-io/appwork/tree/main/gtd"
  spec.metadata["changelog_uri"] = "https://github.com/cnfs-io/appwork/blob/main/CHANGELOG.md"

  # The engine catalog (partitia ARCHITECTURE §9), read by cnfs's recipe resolver and
  # `cnfs engine list`: what this engine needs (gem names), the apps it fits (single, multi,
  # any), where its tables go in a multi-tenant app, what it provides (tags), which installers
  # run before its own, and a note. Lists are space-separated; a missing key is none.
  spec.metadata["partitia.requires"] = "partitia-support partitia-ui"
  spec.metadata["partitia.tenancy"] = "any"
  spec.metadata["partitia.tables"] = "tenant"
  spec.metadata["partitia.provides"] = "gtd actions projects contexts review"
  spec.metadata["partitia.notes"] = "Each owner has their own GTD; the host wires who that is (Appwork::Gtd.current_owner, default current_user)"

  spec.files = Dir.chdir(File.expand_path(__dir__)) do
    Dir["{app,config,db,lib}/**/*", "MIT-LICENSE", "Rakefile", "README.md"]
  end

  spec.add_dependency "rails", "~> 8.1", ">= 8.1.4"
  # The plugin registry (migrations, Tailwind sources), the navigation contract and the config base.
  spec.add_dependency "partitia-support", "~> 0.1.0"
  # The screens' bases (Partitia::Ui::View, ::Component), Phlex and RubyUI (ADR 0008 §3).
  spec.add_dependency "partitia-ui", "~> 0.1.0"
end
