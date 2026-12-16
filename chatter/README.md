# Chatter (appwork-chatter)

`Appwork::Chatter` is a mountable Rails engine for direct and group conversations
between the host's own participant models (people, agents, anything), with messages
delivered live over Turbo Streams. Tables `appwork_chatter_conversations`,
`appwork_chatter_memberships`, `appwork_chatter_messages`.

The engine never names a host model: a participant is any model that includes
`Appwork::Chatter::Participant` (polymorphic memberships and senders).

A pair has one direct conversation (`direct_key`, unique: two requests at once make one).
Deleting a participant ends their memberships but keeps their messages, shown from a former
participant (the sender is nulled). A conversation shows its newest 50 messages, then pages
back ("Earlier messages", a keyset on the message id). Messages have no default scope:
`Conversation#messages` and `Message.chronological` are oldest first.

## Installation

In an app `cnfs new` makes, name it in the recipe (`engines: [..., ui, chatter]`; the
testbed's `chat` recipe): the catalog adds partitia-ui, the installers run, and the template
wires the seams to partitia-iam's signed-in principal. By hand:

```ruby
# Gemfile: appwork's and partitia's gems by name, from gem-local's links (gem-local list)
local_gems = ENV.fetch("RUBY_LOCAL_GEMS_HOME") { File.join(ENV.fetch("XDG_DATA_HOME") { File.join(Dir.home, ".local/share") }, "gems") }
gem "partitia-support", path: "#{local_gems}/partitia-support"
gem "partitia-ui", path: "#{local_gems}/partitia-ui"
gem "appwork-chatter", path: "#{local_gems}/appwork-chatter"
```

```bash
bin/rails generate partitia:support:install    # database.yml reads the engines' migrations
bin/rails generate partitia:ui:install         # Phlex, RubyUI, the shell, Tailwind sources, tokens
bin/rails generate appwork:chatter:install     # mounts /chatter, its seams' initializer, its RubyUI
                                               # components and Tailwind sources; re-runnable
bin/rails db:migrate
```

## Seams

Who is talking (the request's actor), the link a signed-out visitor gets and the base
controller are the app's, set once for every engine (partitia-support's README, "The actor"):
`Partitia::Support.current_actor` (default: the controller's `current_user`),
`Partitia::Support.sign_in_path` and `Partitia::Support.parent_controller`. For chatter alone to
differ: `Appwork::Chatter::ApplicationController.actor_seam = ->(controller) { ... }`, in
`to_prepare`.

`config/initializers/appwork_chatter.rb` (the installer writes it, commented) has chatter's own:

```ruby
# Each model that chats
Partitia::Support.extend_model "Partitia::Iam::Principal", with: "Appwork::Chatter::Participant"

Appwork::Chatter.participant_candidates = -> { Partitia::Iam::HumanPrincipal.order(:name).to_a } # default: no one
```

Signed out (no actor), Messages answers 401 with partitia-ui's sign-in card (the link when
`Partitia::Support.sign_in_path` gives one); so does an actor that isn't a `Participant` (a
warning in the log says why). `participant_candidates` is also who may be added: a conversation is started
only with participants among them, whatever GlobalIDs a request sends. `chatter_display_name` is the participant's `name`, else its
`email`; a model overrides it to show something else.

## Rate limits

Per client IP, through partitia-support's named limits (an app overrides them in
`config/partitia_rate_limits.yml`, `limits.<name>`; 429 past one): `appwork_chatter_message`
(sending, 60 a minute) and `appwork_chatter_conversation` (starting one, 20). They count in
the app's cache store: a null or memory store never limits across processes.

## Screens

Phlex views (`app/views/appwork/chatter`, `Appwork::Chatter::Views::*`) and components
(`app/components/appwork/chatter`) on partitia-ui's bases, rendered in the host's layout
(partitia-ui's shell): no layout, no ERB, no JavaScript of its own. "Messages" is a `:main`
item in partitia-support's navigation registry (contexts `default` and `tenant`), visible to
a participant. Styled with the semantic tokens only; the host's Tailwind compiles the classes
through `app/assets/tailwind/appwork_chatter/engine.css` (the installer adds the `@import`).
RubyUI components used: Badge, Button, Card, Input, Link, NativeSelect, Typography.

The conversation list is `Appwork::Chatter::Inbox` (a query object), starting one
`Appwork::Chatter::StartConversation` (a service); controllers pass plain values to the views.

## Live delivery

A saved message is appended to its conversation's Turbo Stream
(`Appwork::Chatter::Delivery`, synchronous, rendered by the same `MessageItem` component the
page lists) and every open copy of the conversation shows it without a reload. It uses the
host's turbo-rails and Action Cable (a Rails 8 app has both: importmap,
`@hotwired/turbo-rails`, cable `async` in development, `solid_cable` in production); chatter's
gemspec forces neither. Without turbo-rails the page shows new messages on its next load.
Sending is a plain form post (303 back to the conversation; 422 with the error for a blank
one), so it works without JavaScript too. Delivery is best effort: a failure is reported to `Rails.error`, never
raised, so the sender's request still succeeds (its message is kept, and announced).

An edited message (`message.update!(content: ...)`) replaces itself in every open copy
(`Delivery.replace`, by the message's `dom_id`), so a participant that writes its reply as it
streams in (an AI assistant) can update one message as it goes.

## Events

On `Rails.event`, after commit, with the request's tenant, principal and request id in their
context (telemetry shows them as span events). Never a message's content.

| Event | When | Payload |
|---|---|---|
| `chatter.conversation.started` | a conversation is made (direct or group) | `conversation_id`, `kind` |
| `chatter.message.created` | a message is saved, before it is delivered | `message_id`, `conversation_id`, `sender` (a GlobalID) |

No `message.updated`: a reply written as it streams in would send one per chunk. A host reacts
with a job, e.g. to have a non-human participant answer (`config/initializers/extensions.rb`):

```ruby
Partitia::Support.on_event "chatter.message.created", job: "ReplyJob"

class ReplyJob < ApplicationJob
  def perform(message_id:, **) = ...
end
```

## Extending chatter (host apps)

Conversation and Message end with `extension_point`: a host adds to them, add-only, from one
initializer (`Partitia::Support.extend_model "Appwork::Chatter::Conversation", with:
"ConversationExtension"`; partitia-support's README, "Extending an engine's models"). chatter
deletes nothing from its screens; a host that keeps a conversation (`restrict_with_error`)
gets `false` from `destroy`. The dummy's `ConversationExtension` is the sample.

## Seeds

chatter reads a seed set's `chatter/` files (`Partitia::Support::Seeds`, partitia-support's
README), as its seed schema (`db/seed_schema.yml`) says, in this order:

| File | Model | Natural key |
|------|-------|-------------|
| `chatter/conversations.yml` | Conversation (group) | `name` |
| `chatter/memberships.yml` | Membership | `conversation` + `participant` |
| `chatter/messages.yml` | Message | `conversation` + `sender` + `content` |

Participants are the host's records, by label (`participant: ada`, `sender: support_bot`). A
direct conversation needs both members as it is made: a set's `factories.rb` makes it,
`Appwork::Chatter::Conversation.find_or_create_direct(label(:ada), label(:carol))`. Factories ship
in `lib/appwork/chatter/factories` (they build participants with the host's `:person` factory).
The dummy's default set is `test/dummy/db/seeds/default` (`bin/rails db:seed`).

## Development

```bash
bin/rails test
bin/rubocop
APPWORK_TENANTED=1 bin/rails test    # again, inside a tenant of a partitia-tenanted dummy
COVERAGE=1 bin/rails test            # with SimpleCov line coverage (coverage/)
```

`test/dummy` is a host: an ERB layout rendering partitia-ui's shell, the front-end gems in
the Gemfile (not the gemspec), what `partitia:ui:install` and `appwork:chatter:install` wrote,
and fake auth (a switcher that makes you any Person or Agent).

## License

The gem is available as open source under the terms of the
[MIT License](https://opensource.org/licenses/MIT).
