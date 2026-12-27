# 0010. The lifetime of a migration

Date: 2026-12-21

## Status

Accepted

## Context

Copier does not step through versions. An update renders the target version once.
Then it runs every migration between the two versions against it. So each
migration must work with every later template, and the list only grows.

A deleted migration is skipped without a word. A project that jumps across it
updates cleanly but keeps the old state.

## Decision

A migration lives until the next breaking release. That release deletes the older
migrations. It raises the required stop in `_migrations` to the newest version
among them. Its `BREAKING CHANGE:` footer names the stop.

An update from a version before the stop fails before it changes a file. It names
the release line to update to first.

## Consequences

A migration only has to work with the templates of its own release line. The
template keeps few of them.

A project that skips a breaking release updates twice. First it goes to the
newest release of the line of the stop, then on.
