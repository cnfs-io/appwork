# CRM features

What appwork-crm could add, taken from a survey of Twenty CRM's docs and standard objects
(twentyhq/twenty at `a47d3e42`, 2026-12-15). Twenty is AGPL-3.0: we take features and
behaviour from it, never code or schema files.

**Priorities:**
- **P1:** a small team would miss it in the first week of daily use.
- **P2:** a growing team asks for it.
- **P3:** later, large, or needs a new dependency.

Within an area, rows are in priority order. **Where** says which gem owns the work when crm is
not the right home. "Have" lists what crm already does.

## Foundations

These gate rows further down.

| P | Feature | What | Where |
|---|---------|------|-------|
| P1 ✓ | Events | `contact.created`, `deal.stage_changed`, `deal.won`, … emitted from the models. They feed the timeline, webhooks and automation | crm (on support's component families) |
| Deferred | Soft delete and restore | A Deleted list with Restore; delete permanently as a separate action. When it comes: the discard gem, an explicit `kept` scope (no default scope), database-agnostic (our apps run SQLite) | crm |
| P1 ✓ | Created by / updated by | The actor on every record: a person, an API key or an agent | crm, with iam principals |
| P2 | Multi-tenant | Today crm is single-tenant only | crm + partitia-tenanted |
| P2 | URNs | Stable references for the API, events and AI tools | crm + support (ADR 0007) |

## Records

Have: Lead → Contact (+ Company) (+ Deal); configurable stages; owner; notes text; the
company/individual mode.

| P | Feature | What | Twenty ref |
|---|---------|------|------------|
| P1 | Company domain | `domain` (normalised, unique); a logo fetched from the domain; the key for matching email and imports | Companies |
| P1 | Contact uniqueness | Primary email unique among contacts; a duplicate warning on create | People |
| P1 | Deal point of contact | Today a deal has one contact. Make it a named point of contact plus the company's other people | Opportunities |
| P1 | Company account owner | The owner shown and filterable on company, contact and deal lists | Companies |
| P1 | Deal types | A configurable list (like stages) of what a deal is for: a product, programme or offering. A contact has several deals over time, one per type; its page shows which are won, open or not yet offered. A type may name a follow-on type, proposed when a deal of it is won | Salesforce Products, not Twenty |
| P1 | Default price per deal type | A deal type carries a default amount, filled in on a new deal of that type and editable | Salesforce price books, simplified |
| P1 | Deal outcome | On won deals, what happened after the sale: pending → in progress → fulfilled, or cancelled with an optional refund amount and a reason. A won deal stays won (sales history is not rewritten); reports net revenue and which sources, referrers and owners bring deals that are fulfilled. Set in the UI or by the host app (an event or a method), since delivery happens there | Not Twenty |
| P1 | Lost reasons | A configurable list (like stages) chosen when a deal is lost, e.g. withdrew, declined, not eligible (refunded); reported by reason | Opportunities |
| P1 | Follow-on and repeat deals | A deal may link to the deal it follows: the next type after a fulfilled one, or a new attempt after a cancelled or lost one. A cancelled or lost deal is not reopened; a new deal is made and linked | Not Twenty |
| P1 | Referred by | On leads and contacts: who referred them, another contact or a host model (polymorphic, like owner); carried over on conversion; reports by referrer | Not Twenty |
| P1 | Person fields | For individual mode, where the person is the account: address as fields, preferred contact channel, marketing consent (with when it was given), birthday | People |
| P2 | Pipelines per deal type | Each deal type with its own stages, instead of one pipeline for all | Not Twenty |
| P2 | Multiple emails and phones | A primary plus extras; phone country code; every address matches email | People |
| P2 | Social links | LinkedIn on contacts and companies; a website link | People, Companies |
| P2 | Company revenue and size | Annual revenue (currency) and employees, for segmenting | Companies |
| P3 | Custom fields | Host-declared extra fields (typed, in a `custom` jsonb column), shown on forms and lists. Code-declared, not a no-code builder | Data model |

## Activity

Have: polymorphic Activity (note/call/email/meeting) with an author; a feed on each record.

| P | Feature | What | Where |
|---|---------|------|-------|
| P1 ✓ | Tasks | Title, due date, status (todo, in progress, done), assignee, on any CRM record. A "My tasks" screen with overdue first. The follow-up loop a CRM lives on | crm; later linked to gtd as next actions |
| P1 | Timeline | Per record: created, field changes (before → after), stage moves, activity and tasks, with who and when. Built on events; for the field changes, paper_trail (works on SQLite) is the candidate over our own table | crm |
| P1 | Activity on several records | One note or call logged against a contact, its company and a deal at once (Twenty's note and task "targets") | crm |
| P2 | Attachments | Files on any record, through Active Storage | crm |
| P2 | Rich text notes | Formatting in notes and task bodies | crm + partitia-ui (ADR 0008: no engine JavaScript, so a server-rendered editor) |
| P2 | Mentions | `@person` in a note notifies them | crm + chatter |
| P3 | Calls as records | Direction, status, outcome (interested, callback, meeting booked, …) and duration. Fed by a dialer integration | crm |

## Lists and navigation

Have: index screens per resource; the dashboard; the pipeline board.

| P | Feature | What | Where |
|---|---------|------|-------|
| P1 ✓ | Pipeline board | Deals as a kanban by stage. The count and summed amount per column are the pipeline report. Moves with ←/→ and a "move to" select (plain forms); won and lost columns show the last 30 days | crm (`PipelineBoard`, generic, to move to partitia-ui for gtd's Kanban) |
| P1 ✓ | Filters and sort | Typed filters (text contains, date ranges, stage, owner, "mine") and sort by column, kept in the URL (`sort`, `direction`). Small code, not ransack: its helpers are ActionView (not Phlex), its URL names columns and predicates, and "mine" needs the current user. Declared filters and sorts only; no param reaches `order` or `where` raw. Drawn on RubyUI's DataTable (Turbo Frame, debounced search, sort headers); selects and dates apply on change through partitia-ui's Stimulus controller, which its installer writes into the app with RubyUI's | partitia-ui (`Partitia::Ui::List`, `ListTable`, `ListFilters`); crm `Lists::*` |
| P1 ✓ | Pagination | 25 a page (`?page=`), past the last page the last; the count and page links under each list, keeping filters and sort. pagy 43.8 (gem-first: the current release, Ruby 3.3+, only stdlib gems (json, uri, yaml) as dependencies, and RubyUI's DataTablePagination reads a `Pagy::Offset` through its pagy adapter, which uses only `page` and `pages`; its `per_page` calls pagy's pre-9 `items` and would fail, but nothing calls it). `Pagy::Offset` is built in `Partitia::Ui::List` (no controller helper), so every engine's lists page the same way. Kaminari not taken: it patches models and pagy is RubyUI's first adapter | partitia-ui (`Partitia::Ui::List#pagy`, `#records`) |
| P1 ✓ | Search | One search box across contacts, companies, deals and leads, results grouped by kind; each list's text filter is the same `search` scope. `LIKE` through Arel, so SQLite (our apps run SQLite: activerecord-tenanted); SQLite's FTS5 is the later option | crm |
| P2 | Saved views | Name a filter, sort and column set; personal or shared; listed in the section nav | crm (+ partitia-ui) |
| P2 | Column totals | Sum, average and count in list footers (amount, deals per owner) | partitia-ui list base |
| P2 | Bulk actions | Select rows: change owner or stage, delete, export. RubyUI's DataTable row checkboxes, select-all, selection summary and bulk-action bar (`ruby-ui--data-table`) are installed in the app and the lists sit in DataTable already; what is left is the checkboxes in the rows and the actions | crm |
| P2 | Merge duplicates | Pick two or more records and the surviving values; activity, deals and contacts move over | crm |
| P2 | Inline edit | Edit a cell in place (Turbo frame, no JavaScript) | partitia-ui |
| P2 | Group by | A list grouped by stage, owner or status, with subtotals | partitia-ui list base |
| P3 | Favorites | Pin records and views in the nav | crm |
| P3 | Keyboard shortcuts | Move through lists and the board with the arrow keys or j/k; one key to change stage, status or owner; `?` lists them. The keyboard-first alternative to drag-and-drop | partitia-ui (needs JavaScript; ADR 0008 decision) |
| P3 | Command menu | Cmd+K: jump to a record and run actions on it | partitia-ui (needs JavaScript; ADR 0008 decision) |
| P3 | Calendar view | Deals by expected close date; tasks by due date | partitia-ui |

## Import and export

| P | Feature | What | Where |
|---|---------|------|-------|
| P1 | CSV import | Contacts, companies, deals and leads. Map columns to fields (auto by header), preview with invalid cells flagged, then commit | crm |
| P1 | Upsert on import | Match on email (contact), domain (company) or id; update rather than duplicate. Relations link by those keys (a contact's company by domain) | crm |
| P1 | CSV export | Export a list as filtered, or a selection | crm |
| P2 | Full export | Every CRM table as CSV in a zip, for leaving or for backup | crm |
| P3 | Enrichment | Company data from its domain; needs a provider | crm |

## Email and calendar

Twenty's strongest area, and the largest to build.

| P | Feature | What | Where |
|---|---------|------|-------|
| P2 | Participant matching | An email or meeting links to contacts by address and to companies by domain; shown on the deal through its company | crm |
| P2 | Mailbox sync over IMAP | Per user, every few minutes; folders chosen; Spam and Trash never; internal and group mail off by default | a new appwork engine (mail); crm consumes it |
| P2 | Visibility per mailbox | Teammates see the metadata only, the subject, or everything | the mail engine |
| P2 | Blocklist | Addresses and domains never imported; personal and workspace-wide | the mail engine |
| P2 | Contact auto-creation | From sent mail (or sent and received); the company created from the domain | crm, on the mail engine's events |
| P2 | Messages tab on records | The threads on a contact, company or deal; open the full thread | crm |
| P3 | Gmail and Microsoft 365 | OAuth providers beside IMAP | the mail engine |
| P3 | Calendar sync | Google, Microsoft and CalDAV; meetings matched like email; attendees auto-created | a calendar engine |
| P3 | Send and reply from a record | Pick the sending mailbox; the message is logged | the mail engine |
| P3 | Book a meeting from a record | Create the event with invites; it is linked to the record | the calendar engine |
| P3 | Shared inbox | support@ forwarded in; the team sees and replies | the mail engine |
| P3 | Campaigns | Lists from segments, templates with merge fields, unsubscribe topics, open and click stats | a separate engine, not crm |

## Reporting

Have: the dashboard (open deals, pipeline value, recent activity).

| P | Feature | What |
|---|---------|------|
| P1 ✓ | Pipeline by stage | Count and amount per stage: the board's column totals (`DealBoard`); the dashboard's open pipeline |
| P2 | Won and lost over time | Monthly won and lost amounts; win rate; average deal size and days to close |
| P2 | Per owner | Pipeline, won and overdue tasks per owner |
| P2 | Stale deals | Open deals with no activity in N days, or past their expected close date |
| P3 | Time in stage | Needs the stage-change events |
| P3 | Configurable dashboards | Choose charts per dashboard; Twenty's widget grid. Only if the fixed reports prove too narrow |

## AI

| P | Feature | What | Where |
|---|---------|------|-------|
| P2 | Ask the CRM | Chat over CRM data, limited to what the user may see; "this company" aware; read tools first | partitia-ai (testbed); crm supplies the tools |
| P2 | Write tools | Log activity, create a task, move a deal; the agent acts as its own principal and shows on the timeline | partitia-ai + crm |
| P3 | Summaries | A record's history summarised; meeting notes into activity | partitia-ai |
| P3 | MCP server | The CRM's tools offered to Claude and other MCP clients, with API-key or OAuth auth | partitia-ai |

## Automation

Code-first, not a builder.

| P | Feature | What | Where |
|---|---------|------|-------|
| P2 | Outbound webhooks | Record created, updated and deleted, signed (HMAC with timestamp); per endpoint | crm on events (or a partitia webhooks engine) |
| P2 | Lead assignment | Round-robin or least-loaded among `owner_candidates` | crm |
| P2 | Built-in rules | Code-defined and switched on in config: a follow-up task when a deal enters a stage; alert on stale deals; a task-due reminder | crm |
| P3 | Host hooks | Hosts subscribe to crm events in their own code; documented as the automation seam | crm (docs) |

## API and permissions

| P | Feature | What | Where |
|---|---------|------|-------|
| P2 | Visibility by owner | Roles: see all, see own and team's, or see own; edit and delete per role | iam roles + crm policies |
| P2 | JSON API | REST over the CRM resources, with API keys holding a role | crm + iam |
| P3 | Field-level permissions | A role hides a field or makes it read-only (e.g. amount) | iam + crm |
| P3 | Audit log | Every change, every API call and security events, retained | partitia (telemetry or a new audit engine) |

## Not planned

Twenty's metadata platform, which conflicts with code-first engines:
- custom objects;
- the visual workflow builder (with its code, HTTP, form and approval nodes);
- formula fields and validation rules as expressions;
- record-page layout editing;
- the apps SDK and marketplace;
- per-workspace generated GraphQL;
- Zapier.

Also not planned: **drag-and-drop on the board.** Keyboard and screen-reader users cannot
drag, WCAG 2.2 (2.5.7 Dragging Movements) requires a non-drag way anyway, and dragging across
scrolling columns is poor on phones. The board's ←/→ buttons and "Move to" select are that
way; keyboard shortcuts and the command menu (P3) are the upgrade.

The rows above give the code-first equivalents: custom fields declared by the host, rules in
code, the JSON API and webhooks. Billing, credit metering, self-host tooling, SSO, 2FA and
impersonation are not CRM features; they belong to partitia (cognito and iam) or to the host.

## Suggested order for P1

1. ✓ **Events and created by** (branch `crm-p1`). Every later row builds on them. Soft delete
   is deferred (Foundations).
2. ✓ **Tasks, and "My tasks"** (branch `crm-p1`). Reminders and recurring tasks are not
   in it (Automation's built-in rules); nor is gtd.
3. ✓ **Pipeline board**, with stage totals, which also covers "pipeline by stage" in Reporting
   (branch `crm-p1`). No drag-and-drop (Not planned); keyboard shortcuts are P3.
4. ✓ **Filters, sort and search** on every list (branches `crm-p1`; partitia `list-filters`).
   Tasks keep My tasks' due-date groups: filters there are a follow-up.
5. **Deal types (with a default price), deal outcome, lost reasons, follow-on deals, referred
   by and the person fields.** What individual mode needs: the person is the account, the same
   contact closes several deals over time, and what happens after the sale counts.
6. **Company domain, contact uniqueness, the point of contact and the account owner.** The
   uniqueness keys import needs. In individual mode, only contact uniqueness applies.
7. **CSV import with upsert, and CSV export.**
8. **Activity on several records.**
9. **Timeline**, built from events and activity. Last: nothing above depends on it (only
   stale-deal and time-in-stage reporting will use its change history).

**Where the crm stops.** The crm owns the sale: the funnel up to the commitment (won), and what
sales needs to know afterwards (the outcome). The host owns delivery: scheduling, attendance,
completion, refunds as payments. The host reports back only the outcome. A rule for "crm or
host?": about getting someone to commit, or about which efforts bring good commitments → crm;
about delivering what was sold → host.

Each P1 item must work in both modes (`company` and `individual`). Consumers' notes, such as
an app's mapping onto these features, live with that app, not here.
