# 0002. Options are template questions

Date: 2026-11-29

## Status

Accepted

## Context

Projects differ in parts that every template could ship. Examples are a license
and architecture decision records. A separate template for each combination would
copy the shared files. The copies would drift apart, as tpl-project did from
copycat.

## Decision

An option of a project is a question in `copier.yml` of the same template. It has
a default, which keeps what projects had before the question.

The files of the option stay in `template/`. An `_exclude` entry leaves them out
without the answer. Text of the option goes under `{% if %}` in the template
file.

A question is renamed or removed only with `!` and a migration of the answers.

## Consequences

`copier update --defaults` changes nothing in a project when a question appears.
A project turns an option on or off with `--data`. The names, types and defaults
of the questions are public API.
