# Changelog

appwork's engines are released in lockstep: one version (the root `VERSION`) for
appwork-crm, -gtd and -chatter. They depend on partitia `~> 0.1.0`. `cnfs release`
moves Unreleased under the new version, tags `vX.Y.Z` and pushes the gems to the private
gem server.

## Unreleased

## 0.1.0 (2026-12-16)

- First release: appwork-crm (leads, contacts, companies, deals, activity), appwork-gtd
  (capture, clarify, next actions, projects, weekly review) and appwork-chatter (direct
  and group conversations over Turbo Streams), on partitia-support's actor and events and
  partitia-ui's screens.
- Rails `~> 8.1, >= 8.1.4` (8.1.4.1's security fixes), Ruby `>= 3.4`.
