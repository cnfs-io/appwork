# Changelog

appwork's engines are released in lockstep: one version (the root `VERSION`) for
appwork-crm, -gtd and -chatter. They depend on partitia `~> 0.1.0`. `cnfs release`
moves Unreleased under the new version, tags `vX.Y.Z` and pushes the gems to the private
gem server.

## Unreleased

## 0.2.0 (2026-12-18)

## 0.1.1 (2026-12-16)

- gtd's and chatter's 0.1.0 migrations had crm's version, 20261216000100: an app with two of
  them failed to migrate (DuplicateMigrationVersionError). They are 20261216000101 (gtd) and
  20261216000102 (chatter) now; 0.1.0 is yanked from the gem server. An app that ran gtd's or
  chatter's under the old version: mark the new one as run
  (`INSERT INTO schema_migrations VALUES ('20261216000101')`, or `...0102`).

## 0.1.0 (2026-12-16)

- First release: appwork-crm (leads, contacts, companies, deals, activity), appwork-gtd
  (capture, clarify, next actions, projects, weekly review) and appwork-chatter (direct
  and group conversations over Turbo Streams), on partitia-support's actor and events and
  partitia-ui's screens.
- Rails `~> 8.1, >= 8.1.4` (8.1.4.1's security fixes), Ruby `>= 3.4`.
