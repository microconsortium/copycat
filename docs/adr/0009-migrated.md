# 0009. Migrate files the project owns

Date: 2026-11-29

## Status

Accepted

## Context

Some files cannot be split into independent template and project parts. Examples
are package.json, .typos.toml and .gitignore. Rendering them again can overwrite
project edits or conflict with them. Without changes, their initial content could
never evolve.

## Decision

These files are migrated. The project owns them after creation, and Copier
excludes them during update. The template changes them only through versioned,
idempotent migrations with the Python standard library.

Migrations preserve JSON formatting and make line-oriented TOML and gitignore
changes. Updates run with `--trust` and `--conflict rej`. The pre-commit hook
rejects unresolved rejected hunks and conflict markers.

## Consequences

Project edits survive updates and repeated migrations leave the files stable.
Every later template change to these files requires a migration. Users must
trust the template before updating because Copier executes its migration code.
