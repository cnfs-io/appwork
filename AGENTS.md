# AGENTS.md — appwork

Rails engines for functionality only some CNFS apps need: chatter, crm, gtd.
One gem per directory (`<dir>/appwork-<dir>.gemspec`, module `Appwork::<Name>`), built on
partitia's engines (`partitia-support` everywhere) and held to partitia's engine contract.

Read first:

- Plans live in the cnfs docs repo (cnfs-io/docs, `~/spaces/cnfs/cnfs-dev/docs`, project
  `cnfs`, chorus format 2): a unit per gem (`units/<gem>.md`), crm's feature catalog
  (`units/crm.features.md`), items, ROADMAP.md, and the gems' old progress logs
  (`units/<gem>.progress.md`). Its AGENTS.md says how to work there.
- partitia's `ARCHITECTURE.md` (the engine contract) and `AGENTS.md`, in the partitia repo
  (`gem-local path partitia-support`, then its parent).
- `<gem>/AGENTS.md` where a gem has one, then its `README.md`.

Working here:

- Each gem stands alone: `cd <gem> && bin/rails test`, `bin/rubocop` (`cnfs test -r` for all
  three). Tests are Minitest (partitia's support D10): `test/test_helper.rb`, the host app in
  `test/dummy`, FactoryBot's factories in `test/factories`, helpers in `test/support`;
  `COVERAGE=1` adds SimpleCov. RuboCop's settings are `.rubocop-base.yml`, which each gem's
  `.rubocop.yml` inherits (the same file as partitia's). appwork siblings
  resolve through Gemfile `path: "../<dir>"` entries; partitia's engines by gem name from
  gem-local's links (`RUBY_LOCAL_GEMS_HOME`, `gem-local list`). After adding or renaming a
  gem: `gem-local build`.
- Names: gem `appwork-<name>`, require `appwork/<name>`, tables `appwork_<name>_*`,
  generators `appwork:<name>:install`, rake `appwork:<name>:*`, config
  `config_name :appwork_<name>` (`APPWORK_<NAME>_*`).
- Every gemspec carries the engine catalog (partitia `ARCHITECTURE.md` §9); `cnfs new`'s recipe resolver and `cnfs engine list` read it, so the
  keys are a published contract (add keys; never rename or drop one):
  - `partitia.requires`: engines it needs in the app, by gem name (`partitia-support
    partitia-ui`); must cover every `partitia-*`/`appwork-*` runtime dependency
  - `partitia.tenancy`: `single`, `multi` or `any` (required: the catalog entry)
  - `partitia.tables`: where its tables go in a multi-tenant app: `tenant` (`db/migrate`, every
    tenant database: domain data), `global` (`db/global_migrate`) or `none`
  - `partitia.provides`: free-form capability tags
  - `partitia.install_after`: engines whose installer must run before its own
  - `partitia.groups`, `partitia.notes`: Bundler groups; one line to read before choosing it

  Lists are space-separated. `cnfs engine check` checks them (§9); `cnfs engine list` shows them.
- Screens (ADR 0008): Phlex on partitia-ui's bases, in the host's layout, styled with the
  semantic tokens; no layout, ERB, JavaScript or front-end gem in an engine. chatter is the
  model (its README; partitia's `AGENTS.md`, "Screens"). The
  dummy of an engine with screens is a host (front-end gems in its Gemfile, the installers' output
  committed).
- Check RubyGems before building a utility. Before writing general-purpose infrastructure
  (soft delete, auditing and versioning, state machines, pagination, money, search, rate
  limiting, file handling, ...), look for a maintained gem: a release within about 18 months,
  an active repository, a manageable issue count, broad use. Prefer it over our own code
  unless it conflicts with a partitia convention (events, Phlex screens, engine boundaries) or
  costs more than it saves. Prefer database-agnostic gems: our apps run SQLite
  (activerecord-tenanted supports only SQLite). Record the choice and the alternatives
  weighed in the gem's README or the docs repo, including a decision to build it ourselves.
- Avoid `default_scope`: it applies everywhere unseen (associations, joins, counts,
  validations) and `unscoped` drops every scope. Use a named scope, called where it applies.
- Cross-cutting first: before building something in one engine or app, ask whether partitia's
  gems, appwork's engines and the apps would all want it (rate limiting, redaction, an HTTP
  client with timeouts, an installer or console helper). If so, it is a strong candidate for
  partitia-support (or a partitia gem of its own when it needs a dependency support must not
  carry): a seam the engine uses and the app configures in one place, the engine keeping only
  its use of it. Say so to the person and file it in the docs repo's `support` unit rather
  than building it locally (support's D6).
- Commits: on a branch (chorus guards main), the person reviews and pushes. A commit for a
  catalog row carries the trailer `Chorus-Item: <unit>#<slug>` (`chorus features <unit>
  --json`), for an item `Chorus-Item: <id>` (the docs repo's AGENTS.md). New work is
  `chorus new item` in the docs repo, never a plan file here.

## For reviewers and auditors

What appwork is, so a review judges it as what it is (the `cnfs-audit` skill reads this first):

- **A framework, not a product.** Apps mount whichever engines they need (crm, chatter, gtd); LGAT (schools) is
  only the first. Judge a default by whether it is safe for most apps. An app tunes its own:
  one product's needs (a school behind one NAT address, a tenant count) are that app's config,
  not a defect here.
- **Load to assume:** the busiest likely consumer, a multi-tenant SaaS with many tenants and
  users, several Puma workers with threads, and job processes. Shared process state, auth and
  anything crossing tenants is where a mistake costs most.
- **Built on partitia:** the seams, config and decisions below are partitia's; appwork's engines
  use them and add their own. Each engine's config is `config_name :appwork_<name>`
  (`APPWORK_<NAME>_*`), its events are listed in its README, and its models are extension points.
- **Meant to be overridden by the app:**
  - every gem's config (anyway_config: `config/partitia_<gem>.yml`, credentials,
    `PARTITIA_<GEM>_*`);
  - rate limits (`config/partitia_rate_limits.yml`, `limits.<name>`);
  - the actor and sign-in seams (`Partitia::Support.current_actor`, `.sign_in_path`);
  - cognito's after-sign-in and after-sign-out paths and its before-sign-in hook;
  - the model extension interface (`extension_point`, `extend_model`, `on_event`);
  - ui's `host_fields`;
  - tenanted's resolvers and `on_tenant_destroy`.
- **Decided, not gaps** (the docs repo's `units/support.md`, D1-D10, and each gem's unit):
  - SQLite only, one database per tenant (activerecord-tenanted);
  - no `default_scope`, no soft delete;
  - Minitest;
  - `Rails.event` is not durable, so subscribers enqueue jobs;
  - seeds go through the models, not fixtures;
  - services (authentik, telemetry) are the app's, brought up by `cnfs up`, never declared by a gem.
- **Domain notes and ADRs** go to the cnfs docs repo, never into this repo: the glossary and decisions to the unit (`units/<gem>.md`), ADRs to its `adrs/`. Skills that default to `docs/adr/`, `GLOSSARY.md` or `CONTEXT.md` here (domain-modeling, grill-with-docs) write there instead.
- **Known work** is in the docs repo: `chorus list --unit <gem>`. A finding an item covers is
  known, not new.

## What an agent needs to know

Bundling, schemas and CI:

- Partitia's engines come from gem-local: the Gemfiles read `RUBY_LOCAL_GEMS_HOME` (as
  partitia's app template does), so `Gemfile.lock` records this machine's absolute path.
  Another machine or CI bundles with `BUNDLE_FROZEN=false`; only that path line changes.
- `gem-local build` relinks everything from `~/.config/ruby/local-gems` (this repo is listed
  there).
- CI (`.github/workflows/ci.yml`): lint and a test job (`bin/rails test`) on one gem matrix
  (chatter, crm, gtd); the Ruby is `RUBY_VERSION` at the top of the file. The tests run twice
  per gem: as is, and tenanted (`APPWORK_TENANTED=1`: the dummy becomes a partitia-tenanted
  host and the suite runs inside one tenant; `test/support/tenanted.rb`). Run both before a
  commit.
- Under partitia-tenanted, `ActiveRecord::Base` is the global database and an engine's
  models are the tenant's: open transactions on the engine's own `ApplicationRecord`
  (`Appwork::<Name>::ApplicationRecord.transaction`), never `ActiveRecord::Base`'s. The jobs check
  out cnfs-io/partitia (a `PARTITIA_READ_TOKEN` secret if it is private). `cnfs ci` cannot run
  this repo yet: pcm's ruby-ci job mounts only the repo under test, so partitia's engines are
  missing.
- A dummy's test database loads `test/dummy/db/schema.rb`. Regenerate it from migrations,
  not by hand: delete it, migrate a throwaway database
  (`DATABASE_URL=sqlite3:/tmp/x.sqlite3 RAILS_ENV=development bin/rails db:migrate
  db:schema:dump` in `test/dummy`). An existing schema.rb can seed a fresh database and
  hide a stale table.
- Tests sit one directory deeper than the gem name suggests (`test/models/appwork/<name>/`);
  relative fixture paths need `../../../fixtures`.
- partitia-ui's initializers require `app/components` in the host: gtd's dummy keeps a
  `.keep` there.
- The URN partition is `Partitia::Support::UrnConfig` (ADR 0007); no appwork gem mints URNs
  yet.

Screens (Phlex; partitia's `AGENTS.md` has the general traps):

- Phlex dasherizes symbol attribute values: `data: { crm_stat: :open_deals }` renders
  `open-deals`; pass strings.
- A Phlex element given a block yields itself to it: `span(&a_lambda)` calls it with an
  argument (a zero-arity lambda raises); write `span { a_lambda.call }`.
- Don't name a view helper after an HTML element: Phlex's `section` is the element (gtd's
  current tab is `current_tab`).
- RubyUI's `NativeSelect` wraps the select in a `w-fit` div; crm's `full_width` stretches it.
- Inputs get `input_value`: a BigDecimal's `to_s` is `0.1e4`, and Phlex refuses a Float.
- An `sr-only` element (absolute) inside a horizontal scroller widens the whole page unless
  an ancestor inside the scroller is `relative` (crm's `PipelineBoard` is).

Dummies and dev servers:

- crm's dummy: `DUMMY_USER=Yann` (development only) signs in without the switcher, for
  headless screenshots and curl.
- A dummy's `tmp/pids/server.pid` may belong to the person's own server: start a scratch one
  with `-P <scratch>/server.pid` and stop it by that PID.
- In chatter's dummy `current_user` is the fake switcher's participant, so the default
  `current_participant` seam is what the tests exercise.

Extending an engine's models (support D9; partitia-support's README has the interface):

- A model a host may extend ends with `extension_point`, its last statement: crm's Lead,
  Contact, Company, Deal, Task and Activity (not Stage), chatter's Conversation and Message,
  gtd's Action and Project (and iam's Principal). A new model a host may extend gets one; a
  new association or scope goes above it.
- Hosts register add-only modules by name (`Partitia::Support.extend_model`) and react to
  events with jobs (`Partitia::Support.on_event "crm.deal.won", job: "..."`). Never
  `class_eval`, `prepend` or reopen an engine class, and never look for host additions from
  engine code (`respond_to?`): a decision a host may change is a callable slot.
- Events are `<engine>.<record>.<verb>` on `Rails.event` (crm's `crm.deal.won`, chatter's
  `chatter.message.created`), after commit, listed in the engine's README; renaming one is a
  breaking change. partitia-support sets the context (tenant, principal, request id or job) per
  request and job; an engine only reports. `Instrumentable` (ActiveSupport::Notifications) is
  for what has a duration (spans).
- Destroys tolerate a host's refusal (`restrict_with_error`, a callback, a foreign key):
  `destroy`, not `destroy!`, and redirect back with the reason (crm's `destroy_record`, gtd's
  `destroy_or_refuse`).
- Host columns show on crm's show and form screens through partitia-ui's
  `Partitia::Ui.host_fields` (Base's `details(rows, record:)` and `host_form_slot`);
  controllers permit `host_fields(Model)`.
- Each dummy is a host with one sample extension (`test/dummy/app/models/*_extension.rb`,
  `config/initializers/extensions.rb`); crm's also has a host column and table
  (`lgat_referral_source`, `enrollments`) and a job on `crm.deal.won`.

crm:

- Stage names are data: no i18n for them (only `appwork_crm.stages.kinds.*`); filters and
  `data-crm-stage` use the stage's id. Tests start with the default pipeline
  (`test/support/stages.rb`; `stage(:won)` finds one by name).
- Badge colour: won/lost by kind, open stages cycle `OPEN_STAGE_BADGES` by position (Base).
- Task forms post `subject_gid` (a GlobalID, located with `only:` crm's four record classes,
  else 404) and `assignee_gid` (`chosen_owner(fallback, param: :assignee_gid)`), and come
  back to `return_to` through `url_from` (a path in this app; anything else is ignored).
  `DealsController#stage` does the same (the board's moves).
- `money` lives in `Appwork::Crm::Formatting`, shared by `Views::Base` and the components.

gtd:

- `params[:action]` is Rails' (the controller action): an Action's form posts as
  `gtd_action[...]` (`ActionsController::PARAM_KEY`, `Views::Base#param_key`).
- Action's enum has `scopes: false` (`next` is a keyword); use `in_status(:next)` or `next_up`.
