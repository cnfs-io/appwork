# appwork-gtd

Getting Things Done as an engine: capture into the inbox, clarify each item, next actions by
context, waiting for, someday/maybe, projects that need a next action, and the weekly review.
Database-backed; every record belongs to its owner and each owner sees only their own. Phlex
screens on partitia-ui, in the host's layout (ADR 0008). A spike: the MyGTD app comes later.

## Install

```ruby
gem "appwork-gtd"
```

```sh
bin/rails generate appwork:gtd:install   # mount /gtd, seams initializer, RubyUI components, Tailwind sources
bin/rails db:migrate
```

## Settings and seams

`Appwork::Gtd::Config` (`config/appwork_gtd.yml`, credentials `appwork_gtd`, `APPWORK_GTD_*`):
`review_interval_days` (7: when the review is due), `waiting_stale_days` (7: when a
waiting-for is flagged).

gtd never names a host model. Whose GTD it is, the link a signed-out visitor gets and the base
controller are the app's, set once for every engine (partitia-support's README, "The actor"):
`Partitia::Support.current_actor` (default: the controller's `current_user`),
`Partitia::Support.sign_in_path` and `Partitia::Support.parent_controller`. A signed-out visitor
gets partitia-ui's sign-in card (401). For gtd alone to differ:
`Appwork::Gtd::ApplicationController.actor_seam = ->(controller) { ... }`, in `to_prepare`.

## Domain

| model   | |
|---------|--|
| Action  | status inbox → (clarified) next / waiting / someday → done; optional context, project, `start_on` (hidden until then), `due_on`, `waiting_for` |
| Project | active / someday / done / dropped; *stalled* when active with no next action to do now |
| Context | the owner's, ordered (`position`) |
| Review  | one row per weekly review done |

`Clarify` (service) takes an inbox item to its outcome: next, waiting, someday, done, project
(a project named for the item, with the item as its first next action), or trash. Deleting a
project keeps its actions, with no project. `NextActions` and `WeeklyReview` (queries) feed those
screens.

An Action's form posts as `gtd_action[...]`: `params[:action]` is Rails' own.

## Events

On `Rails.event`, after commit (partitia-support's README, "Rails.event: context and names").
Never titles or notes (personal data); who and where are the event's context.

| Event | When | Payload |
|---|---|---|
| `gtd.action.captured` | an item lands in the inbox | `id` |
| `gtd.action.clarified` | Clarify took an inbox item to its outcome | `id`, `outcome` (next, waiting, someday, done, project, trash), `project_id` (project) |
| `gtd.action.completed` | an action is done | `id` |
| `gtd.project.created` | a project is made | `id`, `from_action` (true through Clarify) |
| `gtd.project.completed` | a project is done | `id` |
| `gtd.review.completed` | a weekly review is done | `id` |

A host reacts with a job: `Partitia::Support.on_event "gtd.action.completed", job: "..."`.

## Extending gtd (host apps)

Action and Project end with `extension_point`: a host adds to them, add-only, from one
initializer (`Partitia::Support.extend_model "Appwork::Gtd::Project", with:
"ProjectExtension"`; partitia-support's README, "Extending an engine's models"). A host may
refuse a delete (`restrict_with_error`, a callback, a foreign key from its table): gtd then
redirects back with the reason as an alert. The dummy's `ProjectExtension` keeps a pinned
project.

## Rate limits

Capture is limited per client IP through partitia-support's named limit
`appwork_gtd_capture` (60 a minute; an app overrides it in `config/partitia_rate_limits.yml`,
`limits.appwork_gtd_capture`; 429 past it). It counts in the app's cache store: a null or
memory store never limits across processes.

## Seeds

gtd reads a seed set's `gtd/` files (`Partitia::Support::Seeds`, partitia-support's README), as
its seed schema (`db/seed_schema.yml`) says, in this order; each person's names are their own:

| File | Model | Natural key |
|------|-------|-------------|
| `gtd/contexts.yml` | Context | `owner` + `name` |
| `gtd/projects.yml` | Project | `owner` + `name` |
| `gtd/actions.yml` | Action | `owner` + `title` |

`owner:` is a host record by label; an action's `context:` and `project:` are labels of the
same owner's. Factories ship in `lib/appwork/gtd/factories` (they build owners with the host's
`:person` factory). The dummy's default set is `test/dummy/db/seeds/default` (`bin/rails
db:seed`).

## Development

```sh
bin/rails test && bin/rubocop
APPWORK_TENANTED=1 bin/rails test    # again, inside a tenant of a partitia-tenanted dummy
COVERAGE=1 bin/rails test            # with SimpleCov line coverage (coverage/)
cd test/dummy && bin/rails db:prepare && bin/dev    # seeded; the switcher at the top picks who you are
```
