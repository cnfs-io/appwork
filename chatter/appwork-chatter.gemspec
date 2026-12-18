require_relative "lib/appwork/chatter/version"

Gem::Specification.new do |spec|
  spec.name        = "appwork-chatter"
  spec.version     = File.read(File.expand_path("../VERSION", File.realpath(__dir__))).strip # the repo's, lockstep (realpath: gem-local links)
  spec.authors     = [ "Robert Roach" ]
  spec.email       = [ "rjayroach@gmail.com" ]
  spec.homepage    = "https://github.com/cnfs-io/appwork"
  spec.summary     = "Direct and group conversations between an app's participants, live over Turbo Streams."
  spec.description = "appwork's chat engine: models and services, Phlex screens on partitia-ui (ADR 0008), the host's participants through seams."
  spec.license     = "MIT"
  spec.required_ruby_version = ">= 3.4"

  # Never rubygems.org: the private gem server cnfs release pushes to (cnfs gems; --to sets it)
  spec.metadata["allowed_push_host"] = ENV.fetch("CNFS_GEMS_PUSH_HOST", "http://localhost:9292/private")

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "https://github.com/cnfs-io/appwork/tree/main/chatter"
  spec.metadata["changelog_uri"] = "https://github.com/cnfs-io/appwork/blob/main/CHANGELOG.md"

  # The engine catalog (partitia ARCHITECTURE §9), read by cnfs's recipe resolver and
  # `cnfs engine list`: what this engine needs (gem names), the apps it fits (single, multi,
  # any), where its tables go in a multi-tenant app, what it provides (tags), which installers
  # run before its own, and a note. Lists are space-separated; a missing key is none.
  spec.metadata["partitia.requires"] = "partitia-support partitia-ui"
  spec.metadata["partitia.tenancy"] = "any"
  spec.metadata["partitia.tables"] = "tenant"
  spec.metadata["partitia.provides"] = "chat conversations messages"
  spec.metadata["partitia.notes"] = "The host wires who chats (Appwork::Chatter.current_participant, participant_candidates; cnfs new does with partitia-iam); live delivery needs the app's turbo-rails"

  spec.files = Dir.chdir(File.expand_path(__dir__)) do
    Dir["{app,config,db,lib}/**/*", "MIT-LICENSE", "Rakefile", "README.md"]
  end

  spec.add_dependency "rails", "~> 8.1", ">= 8.1.4"
  # The plugin registry (migrations, Tailwind sources) and the navigation contract.
  spec.add_dependency "partitia-support", "~> 0.2.0"
  # The screens' bases (Partitia::Ui::View, ::Component), Phlex and RubyUI (ADR 0008 §3).
  # No turbo, stimulus, importmap or Tailwind gem: the app's front end is the app's (its
  # Tailwind compiles chatter's classes through app/assets/tailwind/appwork_chatter/engine.css;
  # live delivery uses the app's turbo-rails when it has it, as a Rails 8 app does).
  spec.add_dependency "partitia-ui", "~> 0.2.0"
end
