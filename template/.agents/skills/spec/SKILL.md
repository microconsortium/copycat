---
description: >-
  Clarify a task with the person and write its requirements to docs/specs. Use
  before a new feature, a change across several modules or a task with an
  unclear goal. Not for a small, clear change.
name: spec
---

# Write a spec

<!-- Managed by the template: change it there. -->

A spec is one file with the requirements that a person confirmed. Write no code
here.

## Judge the size

Skip the spec when one sentence describes the change and leaves no choice. Say
so and do the task.

Does the request hold several independent tasks? Name them and ask which one
comes first. Each task gets its own spec.

## Find the facts

Read the code, the docs and the earlier specs. Never ask what the repository can
tell you.

## Ask in rounds

Facts are your work, and decisions belong to the person.

- Ask up to four questions at once. Keep a question that depends on another
  answer for the next round.
- Give your recommended answer to each, with its reason.
- Ask about the behavior, the limits, the errors, the data and what stays out.
- Stop when an answer would no longer change the spec.

## Write the file

Create `docs/specs/<YYYY-MM-DD>-<name>.md`. Write it in the language of
`README.md`, unless `AGENTS.md` names another one.

```markdown
# <The feature>

<What changes and for whom, in one or two sentences.>

## Requirements

1. <One behavior that a person can observe.>

## Scenarios

- **<Case>** (1): when <event>, then <result>.

## Out of scope

- <What this change leaves alone.>

## Acceptance criteria

- [ ] <How to check requirement 1.>
```

- Each requirement has a scenario, and each likely error has one too.
- Say what the system does. Name code only where others depend on it.
- Leave no open question in the file: ask it.
- Link to a document of the customer instead of copying it.

## Confirm it

Read the file once more as a stranger. Fix what is vague, missing or in
conflict. Then ask the person to confirm the requirements.

Then suggest a new session with the task "Implement" and the path of the file.
The questions no longer fill its context.

Cut a large task into slices. Each one works from end to end and merges on its
own.
