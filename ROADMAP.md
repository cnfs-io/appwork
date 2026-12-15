# Roadmap

## D8 — appwork on the partitia names and engine contract (2026-10-22)

- [x] Rename: `appwork-<name>` / `Appwork::<Name>` for chatter, chorus, gtd, manager (was
      micro_manager) and okf (was cnfs_okf); `git mv` so history follows; tables
      `appwork_<name>_*` (migrations edited in place: nothing is released), generators,
      rake, config, i18n keys, factories
- [x] Partitia references on the D1 names (`Partitia::Support`, `partitia-*`); partitia's
      engines by gem name through gem-local, appwork siblings through `../<dir>`
- [x] Gemspecs declare runtime siblings and `required_ruby_version >= 3.2`; lockfiles carry
      arm64-darwin, x86_64-linux-gnu, aarch64-linux-gnu
- [x] Contract: every engine registers; `appwork:<name>:install` for each (re-runnable,
      prints what is left); chorus has one config class (its GitHub token folded in) and
      no host acronym inflection; dummies read the migrations registry in every environment
- [x] gem-local: this repo is a source; `appwork-*` are linked beside `partitia-*`
- [x] Specs green, RuboCop clean, each gem from a fresh clone (gtd: 8 pending, below)

## CI

- [x] An RSpec job beside lint, on one gem matrix (chatter, chorus, gtd, manager, okf), Ruby
      4.0.7 at the top of `.github/workflows/ci.yml`; dependabot follows the renamed dirs
- [ ] First run on GitHub (not pushed yet). If cnfs-io/partitia is private, add a
      `PARTITIA_READ_TOKEN` secret that can read it (the jobs check it out)
- [ ] `cnfs ci` cannot run this repo: pcm's ruby-ci job mounts only the repo under test, so
      partitia's engines are missing, and it bundles frozen while the lockfiles record this
      machine's gem-local path. It needs partitia (or gem-local's home and its targets)
      mounted and `RUBY_LOCAL_GEMS_HOME` set, and an unfrozen bundle for that path line (as
      the GitHub workflow does)
- [x] `cnfs engine check` takes the prefix from each gem's `<prefix>-<dir>.gemspec`, so it runs
      here: every check passes; it warns on chatter's ERB views (D9)

## What is left, per gem

- [x] **gtd:** rebuilt fresh (2026-11-28), database-backed, no OKF and no boards; the old
      spike is kept unbuilt in `gtd.orig/` (its gemspec renamed `.orig` so gem-local and
      `cnfs engine check` skip it). Below, "GTD spike"
- [x] **events:** each engine is its own component, `appwork_<name>.<class>.<verb>`
      (`appwork_okf.sync.run`, `appwork_chatter.message.created`): every engine registers
      the `Appwork` family with `Partitia::Support.component_namespaces`, and telemetry
      subscribes to it (partitia branch `component-families`, 2026-12-15)
- [x] **chatter:** screens in Phlex on partitia-ui (wave 4, 2026-10-23; below, "UI")
- [ ] **chorus:** `AGENTS.md`, `README.md` and `ARCHITECTURE-testing-scope.md` still describe
      the Workspace as the occupier of a workable in places; since plan 011 the subject
      rides on WorkOrder. Needs a readme-authoring pass
- [ ] **manager:** no routes or views; its specs were moved onto chorus' WorkOrder API (they
      predated it)
- [x] **okf, chorus, gtd, manager, chatter:** proven in a fresh app (2026-10-23): the testbed's
      `kitchen-sink` (below)
- [ ] `progress.md`, `patrol.md` and the plan files are history: renamed where mechanical,
      not rewritten

**What an agent needs to know (D8):**
- Partitia's engines come from gem-local: the Gemfiles read `RUBY_LOCAL_GEMS_HOME` (as
  partitia's app template does), so `Gemfile.lock` records this machine's absolute path.
  Another machine or CI bundles with `BUNDLE_FROZEN=false`; only that path line changes.
- `gem-local build` relinks everything from `~/.config/ruby/local-gems` (this repo is listed
  there); run it after adding or renaming a gem.
- A dummy's test database loads `spec/dummy/db/schema.rb`. Regenerate it from migrations,
  not by hand: delete it, migrate a throwaway database
  (`DATABASE_URL=sqlite3:/tmp/x.sqlite3 RAILS_ENV=development bin/rails db:migrate
  db:schema:dump` in `spec/dummy`). An existing schema.rb can seed a fresh database and
  hide a stale table.
- Specs moved one directory deeper by the rename (`spec/models/appwork/<name>/`); relative
  fixture paths need `../../../fixtures`.
- partitia-ui's initializers require `app/components` in the host: gtd's dummy keeps a
  `.keep` there.
- The URN partition is `Partitia::Support::UrnConfig` (ADR 0007); no appwork gem mints URNs
  yet.

## CRM spike (2026-11-27)

- [x] `appwork-crm`: Lead, Contact, Company, Deal, Activity (`appwork_crm_*`); `ConvertLead`
      (service), `Dashboard` (query); Phlex screens on partitia-ui for every resource (index,
      show, new/edit), section tabs under one "CRM" item in support's `:main` registry;
      `appwork:crm:install`; the dummy is a host with seeds and the fake switcher. 45
      examples, RuboCop clean, `cnfs engine check` passes, in the CI matrix
- [x] `Appwork::Crm::Config.mode`: `company` (B2B) or `individual` (B2C, no Companies
      screens or fields); same tables in both
- [x] Configurable stages (2026-11-28): `Stage` (`appwork_crm_stages`: name, position, kind
      open/won/lost) replaces Deal's fixed enum; `Deal belongs_to :stage`, `closed_at` and
      `open`/`closed`/`won`/`lost` by kind. "Pipeline" tab: add, rename, change kind, move
      up/down, delete (refused while a deal is at it; an open and a won stage always kept).
      `Stage.seed_defaults!` / `appwork:crm:seed_stages` (the installer prints it). Deal show:
      stages and parties in the right-hand column
- [ ] Single-tenant only for now (`partitia.tenancy = "single"`); revisit for multi
- [ ] Later: URNs, custom fields, a pipeline board (gtd's Kanban gap), a testbed recipe
- [x] P1 #1 (branch `crm-p1`, 2026-12-15): `Recorded` on leads, contacts, companies and
      deals: creator/updater from `Current.actor`, `appwork_crm.*` events (README, "Domain").
      Soft delete deferred (FEATURES.md)
- [x] P1 #2 (branch `crm-p1`, 2026-12-15): `Task` (`appwork_crm_tasks`: todo / in progress /
      done, due day, optional subject, assignee among `owner_candidates`, `Recorded`,
      `appwork_crm.task.completed`); "Tasks" tab (My tasks: overdue, today, upcoming, no date;
      Done), a Tasks card with quick add on every record, "My overdue tasks" on the dashboard
- [x] P1 #3 (branch `crm-p1`, 2026-12-15): the pipeline board (`/crm/deals/board`, a List /
      Board switch on Deals): `DealBoard` (query: a column per stage with count and amount; won
      and lost only the last 30 days, with "N more"), `PipelineBoard` (generic component: plain
      columns and a card callable, for partitia-ui and gtd later), `DealCard` (← / → and a
      "move to" select, plain forms to `stage` with `return_to`, 303 back). Mine / Everyone;
      the dashboard's pipeline links to it. Drag-and-drop deferred (needs JS: a decision)
- [ ] Features by area and priority (P1–P3), from a survey of Twenty: `crm/FEATURES.md`;
      P1 in its suggested order next

**What an agent needs to know (crm):**
- Phlex dasherizes symbol attribute values: `data: { crm_stat: :open_deals }` renders
  `open-deals`; pass strings.
- RubyUI's `NativeSelect` wraps the select in a `w-fit` div; crm's `full_width` stretches it.
- Inputs get `input_value`: a BigDecimal's `to_s` is `0.1e4`, and Phlex refuses a Float.
- The dummy's `DUMMY_USER=Yann` (development only) signs in without the switcher, for
  headless screenshots and curl.
- Stage names are data: no i18n for them (only `appwork_crm.stages.kinds.*`); filters and
  `data-crm-stage` use the stage's id. Specs start with the default pipeline
  (`spec/support/stages.rb`; `stage(:won)` finds one by name).
- Badge colour: won/lost by kind, open stages cycle `OPEN_STAGE_BADGES` by position (Base).
- A Phlex element given a block yields itself to it: `span(&a_lambda)` calls it with an
  argument (a zero-arity lambda raises); write `span { a_lambda.call }`.
- The dummy's `tmp/pids/server.pid` may belong to the person's own server: start a scratch
  one with `-P <scratch>/server.pid` and stop it by that PID.
- Task forms post `subject_gid` (a GlobalID, located with `only:` crm's four record classes,
  else 404) and `assignee_gid` (`chosen_owner(fallback, param: :assignee_gid)`), and come
  back to `return_to` through `url_from` (a path in this app; anything else is ignored).
  `DealsController#stage` does the same (the board's moves).
- An `sr-only` element (absolute) inside a horizontal scroller widens the whole page unless
  an ancestor inside the scroller is `relative` (`PipelineBoard` is).
- `money` lives in `Appwork::Crm::Formatting`, shared by `Views::Base` and the components.

## GTD spike (2026-11-28)

- [x] `appwork-gtd`, fresh: Action (inbox → next / waiting / someday → done; context,
      project, start and due days, waiting for), Project (active / someday / done / dropped;
      stalled), Context, Review (`appwork_gtd_*`), each owned (`current_owner` seam) and read
      only by its owner; `Clarify` (service), `NextActions` and `WeeklyReview` (queries);
      Phlex screens: Inbox (capture, clarify), Next (by context), Waiting, Someday, Projects,
      Review, Done, Contexts; "GTD" in support's `:main` registry. 46 examples, RuboCop clean
- [ ] The MyGTD app (single user, container, desktop and mobile) around it
- [ ] Later: boards (the Kanban gap), recurring actions, areas of focus, a testbed recipe

**What an agent needs to know (gtd):**
- `params[:action]` is Rails' (the controller action): an Action's form posts as
  `gtd_action[...]` (`ActionsController::PARAM_KEY`, `Views::Base#param_key`).
- Don't name a view helper after an HTML element: Phlex's `section` is the element (the
  current tab is `current_tab`).
- Action's enum has `scopes: false` (`next` is a keyword); use `in_status(:next)` or `next_up`.

## Later: feature flags

- [ ] appwork engines gate their features through partitia-support's seam
      `Partitia::Support.feature?(name, actor:)` (partitia ROADMAP D6.5), so they support
      [flipper](https://github.com/flippercloud/flipper) without depending on it. The app wires
      flipper; the testbed (`~/spaces/cnfs/apps/testbed`) proves it

## Fresh-app proof (partitia D6.5, 2026-10-23)

- [x] Each engine installed into a fresh app: the testbed's `kitchen-sink`
      (`CNFS_APPS_HOME=~/spaces/cnfs/apps/testbed cnfs new kitchen-sink kitchen-sink`):
      multi-tenant, every partitia engine and all five appwork engines, the resolver adding
      partitia-tenanted and partitia-support from the catalog. Every installer ran clean,
      `cnfs template apply partitia` again left `git status` clean, `db:prepare` and `db:seed`
      passed, the app booted; `cnfs services`, `cnfs server`, `cnfs bootstrap --tenant acme`
      and `cnfs smoke --host acme.localhost --login` all ok
- [x] Where the tables go: every appwork engine's tables are domain data, so all five are
      `partitia.tables = "tenant"` (`db/migrate`): each tenant's database (and, by ADR 0003's
      rule, the platform database's schema too; `with_platform`'s guard keeps it to identity).
      The global database has only `partitia_tenanted_tenants`. Checked in kitchen-sink: acme's
      database has okf 3, chorus 16, gtd 3, manager 4, chatter 3 tables, and each engine's
      `ApplicationRecord` reads it inside `with_tenant`
- [x] The engine catalog in every gemspec (`partitia.requires`, `.tenancy`, `.tables`,
      `.provides`, `.install_after`, `.notes`; `AGENTS.md`), checked by `cnfs engine check` §9
- [x] chatter's 500 on `/chatter`: its seams are wired by cnfs's partitia template when the app
      has partitia-iam (a marked block in `config/initializers/appwork_chatter.rb`, which
      chatter's installer writes); signed out it answers 401 with a sign-in card
- [ ] The installers only check `database.yml` and print what is left; chorus' and okf's write
      no initializer yet (chatter's writes its seams', commented)

## UI (ADR 0008)

appwork follows partitia's strategy (docs repo `adrs/0008-headless-engines-ui-in-sibling-gems.md`):
logic in models, services and query objects; screens in Phlex + RubyUI, kept thin.

- [x] chatter (wave 4, 2026-10-23): Phlex views (`Appwork::Chatter::Views::*`) and components on
      partitia-ui's bases, in the host's layout (no layout, ERB, JavaScript or front-end gem of
      its own); "Messages" in support's `:main` registry; semantic tokens only; its installer
      adds its Tailwind sources and the RubyUI components it needs (NativeSelect beyond
      partitia-ui's); `Inbox` (query) and `StartConversation`, `Delivery` (services) hold the
      logic. Proven in the testbed's `chat` app: sign-in, Messages, sending, live delivery to a
      second session, `smoke --login` (screenshots `wave4-*` there)
- [ ] Engines render inside the host's layout and register navigation (chorus, gtd, manager,
      okf: when their screens move)
- [ ] Existing ERB views (chorus, gtd, manager, okf) become Phlex
- [ ] appwork's own components (gtd's Kanban boards: Board, Column, Placement) live in appwork,
      not partitia-ui; decide whether they are one shared appwork gem or per engine

Decisions (wave 4, chatter):

- **No front-end gem in chatter's gemspec** (turbo-rails, stimulus-rails, importmap-rails and
  tailwindcss-rails dropped; partitia-ui added). Live delivery uses the app's turbo-rails, which
  a Rails 8 app has; without it `Delivery` does nothing and the page shows new messages on its
  next load, and the installer says so. ADR 0008 gives appwork screens but no exception for
  front-end gems, so chatter follows partitia-ui.
- **No JavaScript:** the two Stimulus controllers went. The message list keeps to the newest
  with a `flex-col-reverse` box; sending is a plain form, 303 back to the conversation (Turbo
  Drive follows it and the box is empty again), 422 with the error for a blank message; Turbo
  replaces a streamed message whose id is already on the page.
- **Delivery is synchronous** (`Turbo::StreamsChannel.broadcast_append_to` with
  `renderable: MessageItem`, `layout: false`), not a `_later` job: one component renders a
  message on load and live; in development the cable adapter is `async` (in-process), which a
  job in another process could not reach anyway. Production apps get Rails 8's `solid_cable`.
- **Seams:** `current_participant` is a callable given the controller (default: its
  `current_user`), not a method the parent controller must define; `parent_controller`
  defaults to `::ApplicationController`; `sign_in_path` is new. The host wires them; chatter
  never names partitia-iam. cnfs's template does it for an app with iam (principals include
  `Appwork::Chatter::Participant`, candidates are human principals) and includes
  `Partitia::Iam::Authenticatable` in the app's `ApplicationController` so every request knows
  its principal.
- **`install_dev` removed:** its fake-auth switcher and ERB host pages predate partitia-iam; the
  testbed's `chat` recipe is the demo now, and the dummy keeps the fake switcher for specs.
  Reversible from git if a throwaway app without iam needs it again.
- `chatter_display_name` falls back to `name`, then `email` (a principal shows its name).

**What an agent needs to know (chatter, wave 4):**
- A component's class must not share a name with a model: `app/components/appwork/chatter/` and
  `app/models/appwork/chatter/` are both `Appwork::Chatter::*` (hence `MessageItem`, not
  `Message`).
- Stub a generator's private method in a spec inside `described_class.no_commands { ... }`, or
  Thor takes the stub for a command ("Could not find command").
- `turbo_stream_from` in a Phlex view: `include Phlex::Rails::Helpers::TurboStreamFrom`, and
  guard with `view_context.respond_to?(:turbo_stream_from)` (no turbo-rails in the host).
- In the dummy, `current_user` is the fake switcher's participant, so the default seam is what
  the specs exercise.
