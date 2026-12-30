# Releases

How copycat numbers its versions and publishes them.

## Versioning

[SemVer 2.0.0](https://semver.org/spec/v2.0.0.html), tags `vX.Y.Z`, set only by
the `release` job from the squash commit.

The public API is what the projects rely on:

- the names, types, choices and defaults of the questions;
- the answers file and the paths of project files, with their classes;
- `_subdirectory`, `_templates_suffix` and `_min_copier_version`.

A change is breaking when a project needs manual work after `copier update`.
Mark it with `!` in the title and a `BREAKING CHANGE:` footer in the
description. The footer says what the projects do. The `commit-msg` hook requires
both or neither.

| Commit | 0.x (now) | ≥ 1.0.0 |
| --- | --- | --- |
| breaking | minor | major |
| `feat`: backward-compatible addition | patch | minor |
| `fix`, `perf` | patch | patch |
| `refactor` `docs` `test` `style` `build` `ops` `chore` | none | none |

- 0.x follows the caret rule of Cargo and npm. The leftmost non-zero number
  marks breaking changes. Any update within one `0.Y` needs no manual work.
- Tags are immutable: never move, delete or re-push one. The next version fixes
  a bad release.
- No tags by hand and no build metadata.
- 1.0.0: the stable API starts with `1.0.0-alpha.1` on top of the 0.x tags,
  which stay. `.cliff.toml` needs no change.

### Pre-releases

The only suffixes are `-alpha.N`, `-beta.N` and `-rc.N`. Copier sorts tags by PEP
440, ignores other suffixes and skips pre-releases without `--prereleases`. The
stage says how much the API may still change:

| Stage | When | Changes | For |
| --- | --- | --- | --- |
| `alpha.N` | The API is not fixed and the features are incomplete | Anything, breaking too, without notice | Us and trial projects |
| `beta.N` | The features and the API are frozen | Fixes; breaking only when a bug needs it | Real projects that update by hand |
| `rc.N` | No known blockers, and a beta ran on real projects | Fixes of blockers only; no features, no breaking | Anyone who checks before the release |
| `X.Y.Z` | The last `rc` lived without new issues | None: the code is that of the `rc` | Everyone |

- `N` counts up within a stage and restarts at 1 in the next:
  `1.0.0-alpha.2`, `1.0.0-beta.1`, `1.0.0-rc.1`, `1.0.0`.
- A stage goes forward only. Reopening the API starts the alpha of the next
  version.
- Every move to a next stage is deliberate: the commit says it with
  `Release-As: 1.0.0-beta.1`.
- The stable release is an empty commit with `Release-As: 1.0.0` on top of the
  last `rc`.
- Projects take a pre-release with `copier update --prereleases`. Without the
  flag, they stay on the last stable tag.

git-cliff counts stable tags only (`tag_pattern`). While the last tag is a
pre-release, a merge request that releases carries `Release-As:` too. These are
`feat`, `fix`, `perf` and breaking ones.

Without it, the version comes from the last stable tag. That is below the
pre-release, so `prepare` fails.

## Publishing

git-cliff picks the version of each release from the squash commit and writes its
notes. The rules are in [Versioning](#versioning) and `.cliff.toml`.
`Release-As: X.Y.Z` in the message sets the version. A pre-release adds its
stage, as in [Pre-releases](#pre-releases).

| Job | Runs | Does |
| --- | --- | --- |
| `prepare` | in every pipeline | computes the version and the notes |
| `lint` | in merge requests | checks the project, as a bot runs no hooks |
| `project` | after a change to the template | creates a project, runs its hooks and tasks |
| `renovate-config` | after a change of the rules of Renovate | checks them |
| `release` | on `main` | publishes the tag `v<version>` and a GitLab Release with glab |

In a merge request, `prepare` takes the commit it lands as. When `prepare` fails,
the merge request cannot be merged. On 0.0.z, git-cliff gives a breaking change a
patch: `prepare` turns it into 0.1.0.

There is no `CHANGELOG.md`: the notes are in the releases.

### Update of the root

After every release, Renovate opens a separate merge request titled
`chore: update the root from copycat vX.Y.Z`, with fresh locks. That of a patch
merges by itself once the pipeline passes. The same by hand:

```bash
mise x -- copier update --trust --defaults --conflict rej
```

By hand, resolve any rejected hunks and run `mise lock` and the lint.
`.cliff.toml` skips `chore`, and `prepare` shows that this merge request
releases no version.

### Access of the release job

The job signs in with `CI_JOB_TOKEN` (`GLAB_ENABLE_CI_AUTOLOGIN`), so there is no
secret to store or rotate. The Free tier of GitLab.com has no project access
tokens.

The job token has the permissions of the user who started the pipeline. So the
Maintainer who merged the merge request creates the tag and the release.

Two parts of Settings matter:

- Repository → Protected tags lets Maintainers create `v*`.
- CI/CD → Job token permissions keeps **Allow Git push requests to the
  repository** off.

glab creates the tag through the Releases API, not by a push.

### When the release job fails

The version and the notes are in the log and the artifacts of `prepare`. A
Maintainer reruns the job or publishes the same tag with `glab release create`.

The same locally: the next version, then the notes of the unreleased commits.
With nothing to release, the first command prints the last tag and "nothing to
bump":

```bash
mise x -- git-cliff --offline --bumped-version
mise x -- git-cliff --offline --unreleased
```

Without `CI_PROJECT_URL` the notes have no links. `.cliff.toml` skips merge
commits.
