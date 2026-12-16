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

Set these hooks in `config/initializers/appwork_gtd.rb`. gtd never names a host model.

- `Appwork::Gtd.current_owner`: callable `(controller)`, whose GTD it is. Default: `current_user`.
- `Appwork::Gtd.sign_in_path`: callable `(controller)`, the link shown to a signed-out visitor.
- `Appwork::Gtd.parent_controller`: default `"::ApplicationController"`.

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

## Development

```sh
bin/rails test && bin/rubocop
APPWORK_TENANTED=1 bin/rails test    # again, inside a tenant of a partitia-tenanted dummy
COVERAGE=1 bin/rails test            # with SimpleCov line coverage (coverage/)
cd test/dummy && bin/rails db:prepare && bin/dev    # seeded; the switcher at the top picks who you are
```
