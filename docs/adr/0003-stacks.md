# 0003. Stacks are templates of their own

Date: 2026-11-29

## Status

Accepted

## Context

Some additions to a project are too large for a question of copycat. They are
the files of a framework or a platform. Their owners and pace of releases
differ.

As options, they would make the base template slow to change and hard to test.

The base tools of a language are smaller:

- a fragment of the mise config;
- the base configs of its linters;
- a few seeds.

## Decision

The base tools of a language are an option of copycat (ADR 0002). They are an
answer of the multiselect question `languages`.

A stack is a separate Copier template applied on top of copycat. An example is
the files of a framework or a platform. It keeps its answers in
`.copier-answers.<stack>.yml`. Its paths never overlap with those of the base.

An addition is a stack when one of these holds:

- it has another owner;
- it has its own release pace;
- it has a large volume.

Otherwise it is a question of copycat.

## Consequences

The base and every stack release and update independently. A project updates each
with `copier update -a <answers file>`.

Shared tools such as `mise` keep base fragments in `.config/mise/conf.d/`. The
base, the languages, the stacks and the project's `.mise.toml` do not overwrite
one another.

copycat pins and bumps the tools of a language like its own. A stack builds on
the languages of its project. Changes that span the base and a stack need two
merge requests in order.
