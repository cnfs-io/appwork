# AGENTS.md — appwork

Rails engines for functionality only some CNFS apps need: chatter, chorus, crm, gtd, manager, okf.
One gem per directory (`<dir>/appwork-<dir>.gemspec`, module `Appwork::<Name>`), built on
partitia's engines (`partitia-support` everywhere) and held to partitia's engine contract.

Read first:

- `ROADMAP.md` — what is done, what is left per gem, and what an agent needs to know.
- partitia's `ARCHITECTURE.md` (the engine contract) and `AGENTS.md`, in the partitia repo
  (`gem-local path partitia-support`, then its parent).
- `<gem>/AGENTS.md` where a gem has one (chorus), then its `README.md` and `progress.md`
  (`progress.md` is a history log, not maintained docs).

Working here:

- Each gem stands alone: `cd <gem> && bundle exec rspec`, `bin/rubocop`. appwork siblings
  resolve through Gemfile `path: "../<dir>"` entries; partitia's engines by gem name from
  gem-local's links (`RUBY_LOCAL_GEMS_HOME`, `gem-local list`). After adding or renaming a
  gem: `gem-local build`.
- Names: gem `appwork-<name>`, require `appwork/<name>`, tables `appwork_<name>_*`,
  generators `appwork:<name>:install`, rake `appwork:<name>:*`, config
  `config_name :appwork_<name>` (`APPWORK_<NAME>_*`).
- Every gemspec carries the engine catalog (partitia `ARCHITECTURE.md` §9), beside
  `partitia.services`; `cnfs new`'s recipe resolver and `cnfs engine list` read it, so the
  keys are a published contract (add keys; never rename or drop one):
  - `partitia.requires`: engines it needs in the app, by gem name (`partitia-support
    appwork-okf`); must cover every `partitia-*`/`appwork-*` runtime dependency
  - `partitia.tenancy`: `single`, `multi` or `any` (required: the catalog entry)
  - `partitia.tables`: where its tables go in a multi-tenant app: `tenant` (`db/migrate`, every
    tenant database: domain data), `global` (`db/global_migrate`) or `none`
  - `partitia.provides`: free-form capability tags
  - `partitia.install_after`: engines whose installer must run before its own
  - `partitia.groups`, `partitia.notes`: Bundler groups; one line to read before choosing it

  Lists are space-separated. `cnfs engine check` checks them (§9); `cnfs engine list` shows them.
- Screens (ADR 0008): Phlex on partitia-ui's bases, in the host's layout, styled with the
  semantic tokens; no layout, ERB, JavaScript or front-end gem in an engine. chatter is the
  model (its README; partitia ROADMAP, "What an agent needs to know (D9 first cut)"). The
  dummy of an engine with screens is a host (front-end gems in its Gemfile, the installers' output
  committed).
- Check RubyGems before building a utility. Before writing general-purpose infrastructure
  (soft delete, auditing and versioning, state machines, pagination, money, search, rate
  limiting, file handling, ...), look for a maintained gem: a release within about 18 months,
  an active repository, a manageable issue count, broad use. Prefer it over our own code
  unless it conflicts with a partitia convention (events, Phlex screens, engine boundaries) or
  costs more than it saves. Prefer database-agnostic gems: our apps run SQLite
  (activerecord-tenanted supports only SQLite). Record the choice and the alternatives
  weighed in the gem's README or ROADMAP, including a decision to build it ourselves.
- Avoid `default_scope`: it applies everywhere unseen (associations, joins, counts,
  validations) and `unscoped` drops every scope. Use a named scope, called where it applies.
- Commit to main; the person reviews and pushes.
