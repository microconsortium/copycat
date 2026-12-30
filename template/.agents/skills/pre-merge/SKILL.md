---
description: >-
  Check a finished change before its merge request or pull request. Run the
  checks, get a review with a fresh context, simplify the code and try the app.
  Use when the work is done, before the change request opens.
name: pre-merge
---

# Check a change before its request

<!-- Managed by the template: change it there. -->

Follow the steps in order. A step that changes code starts a new round. After
three rounds, stop and give the person what is still open.

## Run the checks

Run `mise run -c lint` and all tests of the project. Fix the cause of a failure.
Never weaken a rule or a test to pass.

## Get a fresh review

The author of a change overlooks its gaps. Start two reviewers with a context of
their own, such as subagents. Without them, ask the person to review in a new
session.

Give each one the diff against the default branch and its question. Keep your
own view of the change out of it:

- **Requirements**: does the change meet each requirement of its spec in
  `docs/specs/`, and nothing beyond? Without a spec, take the request of the
  person.
- **Standards**: is it correct, and does it follow `AGENTS.md`,
  `CONTRIBUTING.md` and the code around it? A review command of your tool can do
  this part.

A finding names the file, the line and the case that fails. Confirm each one
before you fix it, and drop the wrong ones.

## Simplify

Remove copies, unused options, dead code and comments that repeat the code. The
behavior stays the same.

## Try it

Start the app, or call the changed code, as its user would. Go through the
scenarios of the spec.

## Hand it over

Tell the person what stays open and what you could not try. Write the title and
the description of the request by `CONTRIBUTING.md`. Open it only when the
person asked for that.
