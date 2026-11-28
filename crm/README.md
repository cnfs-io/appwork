# appwork-crm

A light CRM engine: leads worked and converted into contacts (and, in company mode, their
companies) and deals; deals moved through the app's pipeline of stages until won or lost; activity (notes,
calls, emails, meetings) on any of them. Phlex screens on partitia-ui, in the host's layout
(ADR 0008). A spike: single-tenant, no custom fields, no events yet.

## Install

```ruby
gem "appwork-crm"
```

```sh
bin/rails generate appwork:crm:install   # mount /crm, seams initializer, RubyUI components, Tailwind sources
bin/rails db:migrate
bin/rails appwork:crm:seed_stages        # the default pipeline, once (CRM > Pipeline edits it)
```

## Mode

`Appwork::Crm::Config` (anyway_config: `config/appwork_crm.yml`, credentials `appwork_crm`,
`APPWORK_CRM_*`):

| key        | default   | |
|------------|-----------|--|
| `mode`     | `company` | `company` (B2B: Companies screens, contacts at companies, conversion finds or makes the lead's company) or `individual` (B2C: no companies anywhere in the UI) |
| `currency` | `USD`     | the unit money is shown in |

The tables are the same in both modes (`company_id` is nullable), so switching mode loses nothing.

## Seams

Set in `config/initializers/appwork_crm.rb`. crm never names a host model.

- `Appwork::Crm.current_owner`: callable `(controller)`, the acting user. It owns what it creates and authors activity. Default: `current_user`.
- `Appwork::Crm.owner_candidates`: callable `()`, whom records may be assigned to. Default: none (the creator owns it).
- `Appwork::Crm.sign_in_path`: callable `(controller)`, the link shown to a signed-out visitor.
- `Appwork::Crm.parent_controller`: default `"::ApplicationController"`.

## Domain

| model    | |
|----------|--|
| Lead     | status open → contacted → qualified (or disqualified) → converted (`ConvertLead`) |
| Contact  | a person; at a company in company mode |
| Company  | company mode only |
| Stage    | the pipeline, in `position` order; `kind` open, won or lost (won and lost close a deal). Always an open and a won stage; one a deal is at can't be deleted. `Stage.seed_defaults!` (`appwork:crm:seed_stages`): Qualification, Proposal, Negotiation, Won, Lost, when there are none |
| Deal     | `belongs_to :stage`, starting at the first open one; `closed_at` stamped at a won/lost stage, cleared when it reopens; `Deal.open`/`closed`/`won`/`lost` by kind |
| Activity | polymorphic `subject` (any of the above), `kind` note/call/email/meeting, `author` (host model) |

`Dashboard` (query) feeds the overview; `ConvertLead` (service) does lead → contact (+ company) (+ deal) in one transaction.

## Development

```sh
bundle exec rspec && bin/rubocop
cd spec/dummy && bin/rails db:prepare db:seed && bin/dev     # switcher at the top picks who you are
APPWORK_CRM_MODE=individual bin/dev                          # B2C
```
