# 0004. File classes and their manifest

Date: 2026-11-30

## Status

Accepted

## Context

Template updates need different behavior for different files:

- some must stay identical to the template;
- some are created once;
- some are extended by the project;
- some evolve through migrations.

Without a clear inventory, ownership rules drift.

## Decision

Every rendered path belongs to one of five classes: `managed`, `reference`,
`composite`, `seed` or `migrated`. The one exception is the service file
`.copier-answers.yml`.

`managed` paths and their SHA-256 hashes live in
`template/.config/mise/managed.sha256.jinja`, in the format of `sha256sum`. A
path that only some answers render stands under `{% if %}` of those answers.

`_exclude` of `copier.yml` keeps `seed` and `migrated` paths out of updates.

## Consequences

Each project gets `.config/mise/managed.sha256` for its own answers. It is the
single source of truth for the `managed` files of the project. `lint:managed`
checks it with `sha256sum --check`, and `lint:template` diffs its paths.

The template checks its hashes the same way. Its renders give every answer each
of its values.

`copier.yml` keeps the exclusions of `seed` and `migrated` paths explicit. The
project root needs no separate manifest file. Only Copier changes
`.copier-answers.yml`.
