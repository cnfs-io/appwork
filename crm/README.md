# appwork-crm

A light CRM engine: leads worked and converted into contacts (and, in company mode, their
companies) and deals; deals moved through the app's pipeline of stages until won or lost; activity (notes,
calls, emails, meetings) on any of them. Phlex screens on partitia-ui, in the host's layout
(ADR 0008). Single- or multi-tenant (partitia-tenanted); no custom fields.

## Install

```ruby
gem "appwork-crm"
```

```sh
bin/rails generate appwork:crm:install   # mount /crm, seams initializer, RubyUI components, Tailwind sources
bin/rails db:migrate
bin/rails appwork:crm:seed_stages        # the default pipeline, once (CRM > Pipeline edits it)
```

In a tenanted app (partitia-tenanted) each tenant has its own pipeline: crm registers a
`Partitia::Tenanted.after_provision` hook that seeds a new tenant's, and `seed_stages` seeds
every tenant that already exists.

## Mode

`Appwork::Crm::Config` (anyway_config: `config/appwork_crm.yml`, credentials `appwork_crm`,
`APPWORK_CRM_*`):

| key        | default   | |
|------------|-----------|--|
| `mode`     | `company` | `company` (B2B: Companies screens, contacts at companies, conversion finds or makes the lead's company) or `individual` (B2C: no companies anywhere in the UI) |
| `currency` | `USD`     | the unit money is shown in |
| `sources`  | `website referral event outbound partner other` | where a lead may come from, in the order the screens offer them; each is labelled `appwork_crm.leads.sources.<source>`, else humanized. ENV takes a comma list |

The tables are the same in both modes (`company_id` is nullable), so switching mode loses nothing.

## Rate limits

Per client IP, through partitia-support's named limits (an app overrides them in
`config/partitia_rate_limits.yml`, `limits.<name>`; 429 past one): `appwork_crm_create`
(each create, 60 a minute), `appwork_crm_search` (the search box, 120) and
`appwork_crm_convert` (converting a lead, 30). They count in the app's cache store: a
null or memory store never limits across processes.

## Seams

crm never names a host model. Who works the CRM (the request's actor: it owns what it creates
and authors activity), the link a signed-out visitor gets and the base controller are the
app's, set once for every engine (partitia-support's README, "The actor"):
`Partitia::Support.current_actor` (default: the controller's `current_user`),
`Partitia::Support.sign_in_path` and `Partitia::Support.parent_controller`. A signed-out visitor
gets partitia-ui's sign-in card (401). For crm alone to differ:
`Appwork::Crm::ApplicationController.actor_seam = ->(controller) { ... }`, in `to_prepare`.

crm's own, in `config/initializers/appwork_crm.rb`:

- `Appwork::Crm.owner_candidates`: callable `()`, whom records may be assigned to. Default: none (the creator owns it).

## Domain

| model    | |
|----------|--|
| Lead     | status open → contacted → qualified (or disqualified) → converted (`ConvertLead`) |
| Contact  | a person; at a company in company mode. `email` is stored stripped and lowercased, and unique |
| Company  | company mode only |
| Stage    | the pipeline, in `position` order; `kind` open, won or lost (won and lost close a deal). Always an open and a won stage; one a deal is at can't be deleted. `Stage.seed_defaults!` (`appwork:crm:seed_stages`): Qualification, Proposal, Negotiation, Won, Lost, when there are none |
| Deal     | `belongs_to :stage`, starting at the first open one; `closed_at` stamped at a won/lost stage, cleared when it reopens; `Deal.open`/`closed`/`won`/`lost` by kind |
| Activity | polymorphic `subject` (any of the above), `kind` note/call/email/meeting, `author` (host model) |
| Task     | `title`, `notes`, `due_on`; `status` todo → in_progress → done (`completed_at` stamped when done, cleared when reopened); optional polymorphic `subject` (a lead, contact, company or deal, or none); `assignee` (host model, among `owner_candidates`; default the creator). Scopes `open`, `overdue`, `due_today`, `upcoming`, `undated`, `assigned_to(x)`, `by_due`, `recently_completed` (no default scope). "My tasks" (`MyTasks` query: overdue, today, upcoming, no date; done) and a Tasks card on each record |

Leads, contacts, companies, deals and tasks are partitia-support's `Recorded`:

- **Who:** `creator` and `updater` are the request's actor (`Partitia::Support::Current.actor`),
  polymorphic like `owner`, blank from the console (set it there with
  `Partitia::Support::Current.set(actor: ...) { ... }`).
- **Events** (`Rails.event`, after commit; who and where are the event's context, the
  principal and tenant, never its payload; a host reacts with `Partitia::Support.on_event`):

  | event | payload |
  |-------|---------|
  | `crm.<record>.created`, `.updated`, `.destroyed` (`lead`, `contact`, `company`, `deal`, `task`) | `id`, `changed` (attribute names on update; never values). No `.updated` when nothing changed (a touch, a save of the same values) |
  | `crm.deal.stage_changed` | `id`, `from_stage_id`, `to_stage_id` |
  | `crm.deal.won`, `.lost` | `id`, `amount`, `contact_id` |
  | `crm.lead.converted` | `id`, `contact_id`, `deal_id` |
  | `crm.task.completed` | `id`, `subject_type`, `subject_id`, `assignee` (a GlobalID); when it becomes done |

  Events and extension points are public API: renaming or removing one is a breaking change.

## Extending crm (host apps)

How a host adds to crm without overriding it (partitia-support's README, "Extending an
engine's models"; support D9):

- **Extension points:** Lead, Contact, Company, Deal, Task and Activity end with
  `extension_point`. Stage doesn't (the pipeline is crm's policy). One initializer lists what
  the host adds, by name: `Partitia::Support.extend_model "Appwork::Crm::Contact", with:
  "ContactExtension"`. Add-only: a module that would replace a crm method, scope or
  association refuses to boot.
- **Reactions:** `Partitia::Support.on_event "crm.deal.won", job: "EnrollFromDealJob"`,
  the events above; never an `after_commit` in an extension.
- **Host columns** on crm's tables: a migration in the host's `db/migrate`, prefixed and
  nullable. crm's show and form screens (leads, contacts, companies, deals) show the ones the
  host declares with `Partitia::Ui.host_fields "Appwork::Crm::Contact", show: [...], form:
  [...]`, and permit the form's.
- **Refused deletes:** a host may keep a record from being deleted (`dependent:
  :restrict_with_error` in its extension, a callback, or a foreign key from its table).
  crm's delete then redirects back to the record with the reason as an alert, never a 500.
- The dummy app is a host: `test/dummy/config/initializers/extensions.rb`,
  `app/models/contact_extension.rb` (enrollments, a host table, keep a contact), the
  `lgat_referral_source` column, shown on the contact's screens.

## Screens

Tabs under one "CRM" item: Overview (dashboard), Tasks (My tasks), Leads, Contacts, Companies
(company mode), Deals, Pipeline (the stages). Each resource has index, show and new/edit.

Deals has a List / Board switch. The board (`/crm/deals/board`, `DealBoard` query,
`PipelineBoard` component) has a column per stage in pipeline order, each with its count and
summed amount. Won and lost columns show only deals closed in the last
`DealBoard::CLOSED_WINDOW` (30 days), with an "N more" link to the list at that stage. Cards
show the company (company mode) and the contact, amount, owner, expected close (red when an
open deal is past it) and a mark for overdue tasks. Each card moves with ← / → or a "move to"
select: plain forms that PATCH `/crm/deals/:id/stage` with `return_to`, answered 303 back to the
board. `?scope=mine` shows only the acting user's deals. On a phone the columns scroll sideways
inside the board. There is no drag-and-drop: it needs JavaScript (the crm unit's D4 in the cnfs docs repo).

Every list (leads, contacts, companies, deals) filters, sorts and pages from the query string,
on partitia-ui's list base (`Partitia::Ui::List`; `Lists::Leads`, `::Contacts`, `::Companies`,
`::Deals` declare what each offers): a text filter (`q`, the model's `search` scope), selects
(lead status and source, deal stage by id or `won`/`lost`/`all`, company, industry), owner
(`mine`, `none` or an owner candidate's GlobalID) and date ranges (`created_from`/`_to`, a
deal's `close_from`/`_to`), `sort=<column>&direction=asc|desc` from the column headers, and
`page=` (25 a page, pagy). Leads default to active, deals to open. Individual mode has no
company filter, column or sort. The screens draw it with partitia-ui's `ListTable`, on RubyUI's
DataTable: the search box submits as you type (debounced), a select or date applies when it
changes, and both swap only the list's Turbo Frame and update the address bar. That needs the
host's Stimulus controllers from partitia-ui's installer (crm ships no JavaScript); without
them, or without JavaScript, the filters wait for Apply. Every control is a GET: a filtered
list is a link. The deals list's total is of every deal it matches, not just the page.

The search box on every crm screen (`/crm/search?q=`) shows leads, contacts, companies
(company mode) and deals that match, ten of each with a link to the whole list filtered the
same way. `search` (`Searchable`) is `LIKE` through Arel, so it runs on SQLite (our apps'); a
deal matches by its name, its contact's or its company's. SQLite's FTS5 is the later option.

`Dashboard` (query) feeds the overview; `ConvertLead` (service) does lead → contact (+ company) (+ deal) in one transaction: a contact
that already has the lead's email is reused (and announces no `crm.contact.created`), and a company
is found by name, then by the email's domain against its website, before one is made.

## Seeds

crm reads a seed set's `crm/` files (`Partitia::Support::Seeds`, partitia-support's README),
as its seed schema (`db/seed_schema.yml`) says, in this order, each found again by its natural
key:

| File | Model | Natural key |
|------|-------|-------------|
| `crm/stages.yml` | Stage | `name` |
| `crm/companies.yml` | Company | `website`, else `name` |
| `crm/contacts.yml` | Contact | `email`, else `first_name` + `last_name` |
| `crm/deals.yml` | Deal | `name` + `contact` |
| `crm/leads.yml` | Lead | `email`, else `first_name` + `last_name` |
| `crm/activities.yml` | Activity | `subject` + `body` |
| `crm/tasks.yml` | Task | `title` + `subject`, else `title` |

Attributes are the models' (associations by label: `owner: yann`, `stage: won`, `subject:
alice_basic`); `_actor: <label>` records who created a row. A tenant's pipeline is already
seeded when it is provisioned, so `crm/stages.yml` only names (or adds) stages. Factories ship in
`lib/appwork/crm/factories` (`:appwork_crm_lead`, `:appwork_crm_deal`, ...) for a set's
`factories.rb`. The dummy's default set is `test/dummy/db/seeds/default` (`bin/rails db:seed`).

## Development

```sh
bin/rails test && bin/rubocop
APPWORK_TENANTED=1 bin/rails test    # again, inside a tenant of a partitia-tenanted dummy
COVERAGE=1 bin/rails test            # with SimpleCov line coverage (coverage/)
cd test/dummy && bin/rails db:prepare db:seed && bin/dev     # switcher at the top picks who you are
APPWORK_CRM_MODE=individual bin/dev                          # B2C
```
