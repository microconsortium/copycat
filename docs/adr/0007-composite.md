# 0007. Split base and project configs

Date: 2026-11-30

## Status

Accepted

## Context

Projects customize files that also receive template updates. Writing the same
lines from both sides loses changes or produces rejected hunks. Some tools
support includes or `extends`, while others only allow separate sections in one
file.

## Decision

The mechanism of the tool decides:

- **`conf.d` or `extends`**: the template stores its `managed` base in
  `.config/<tool>/base.*`. The project owns the root config, a `seed` that
  inherits from it.
- **Rules in directories**: the template owns a `Base` (`managed`) folder, the
  project a `Project` (`seed`) folder.
- **No includes**: a `composite` file has markers between the two parts.

The marker is `## Project` in `AGENTS.md` and `CONTRIBUTING.md`. `CODEOWNERS` has
`# Project` and `# Managed by the template`.

## Consequences

Projects edit familiar root config files and can override base settings. Template
updates change `.config/<tool>/base.*` and leave the project extensions alone.
Edits too close to a marker in `composite` files can still conflict.
