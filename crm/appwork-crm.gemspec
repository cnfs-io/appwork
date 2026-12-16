require_relative "lib/appwork/crm/version"

Gem::Specification.new do |spec|
  spec.name        = "appwork-crm"
  spec.version     = Appwork::Crm::VERSION
  spec.authors     = [ "Robert Roach" ]
  spec.email       = [ "rjayroach@gmail.com" ]
  spec.homepage    = "TODO"
  spec.summary     = "A light CRM: leads, contacts, companies, deals and their activity."
  spec.description = "appwork's CRM engine: models and services, Phlex screens on partitia-ui (ADR 0008), " \
                     "company-based or individual-based (Appwork::Crm::Config.mode), the host's users through seams."
  spec.license     = "MIT"
  spec.required_ruby_version = ">= 3.4"

  # Prevent pushing this gem to RubyGems.org. To allow pushes either set the "allowed_push_host"
  # to allow pushing to a single host or delete this section to allow pushing to any host.
  spec.metadata["allowed_push_host"] = "TODO: Set to 'http://mygemserver.com'"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "TODO: Put your gem's public repo URL here."
  spec.metadata["changelog_uri"] = "TODO: Put your gem's CHANGELOG.md URL here."

  # The engine catalog (partitia ARCHITECTURE §9), read by cnfs's recipe resolver and
  # `cnfs engine list`: what this engine needs (gem names), the apps it fits (single, multi,
  # any), where its tables go in a multi-tenant app, what it provides (tags), which installers
  # run before its own, and a note. Lists are space-separated; a missing key is none.
  spec.metadata["partitia.requires"] = "partitia-support partitia-ui"
  spec.metadata["partitia.tenancy"] = "single"
  spec.metadata["partitia.tables"] = "tenant"
  spec.metadata["partitia.provides"] = "crm leads contacts companies deals tasks"
  spec.metadata["partitia.notes"] = "Company-based or individual-based (APPWORK_CRM_MODE); the host wires who owns records (Appwork::Crm.current_owner, default current_user); no per-record visibility yet: everyone signed in sees every record"

  spec.files = Dir.chdir(File.expand_path(__dir__)) do
    Dir["{app,config,db,lib}/**/*", "MIT-LICENSE", "Rakefile", "README.md"]
  end

  spec.add_dependency "rails", ">= 8.1.3"
  # The plugin registry (migrations, Tailwind sources), the navigation contract and the config base.
  spec.add_dependency "partitia-support"
  # The screens' bases (Partitia::Ui::View, ::Component), Phlex and RubyUI (ADR 0008 §3).
  spec.add_dependency "partitia-ui"
end
