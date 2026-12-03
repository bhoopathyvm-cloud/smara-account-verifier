# Working conventions (people and agents)

This repository is public and independent: everything needed to work on it is
here. Read [CONTEXT.md](CONTEXT.md) for the words, [docs/architecture.md](docs/architecture.md)
for the design, [docs/spec/](docs/spec/) for the format and the algorithm,
and [docs/handover.md](docs/handover.md) for the current status.

## Branches and changes

- Never commit to `main`. Every change gets its own branch, named after the
  OpenSpec change it implements (for example `initial-verifier`), and reaches
  `main` through a pull request.
- Work is spec-driven: a change starts as `openspec/changes/<name>/` with
  `proposal.md`, `tasks.md` and spec deltas under `specs/`. The accepted
  requirements live in `openspec/specs/`.
- Archive a change (move it to `openspec/changes/archive/`) only when
  **every** task in its `tasks.md` is `- [x]`. A partly done change stays
  active, with its open tasks listed. Never tick a box you did not satisfy.
  CI enforces this (`tool/check_archived_changes_complete.sh`).

## Before every commit

- Enable the hook once per clone: `git config core.hooksPath tool/git-hooks`.
  It scans for secrets, formats the staged Dart files, and runs
  `dart format --set-exit-if-changed .` and `dart analyze --fatal-infos`.
- Run `dart pub get` before formatting, so the analyzer sees the packages.
- Never commit with `--no-verify`.
- Run `dart test` before pushing. CI runs format, analyze, tests and the
  builds for every platform; a red pull request does not merge.

## Public-repository safety

Before every push, check the whole diff (and new history) for secrets,
keys, `.env` files, private paths, personal names or e-mail addresses,
internal host names, confidential business information (prices, investor or
customer material) and anything copied from a private repository.
`tool/check_secrets.sh --tree` does the mechanical part; a person or agent
reads the diff for the rest. Commits use the GitHub noreply address.
Test data is synthetic, signed with test keys.

## Guards

Tests that protect a rule are guards. Never weaken, skip or delete a guard to
make a change pass; fix the change. Each guard is described in its own file
in [docs/agents/test-guards/](docs/agents/test-guards/) (what it checks and
which bug it catches); a new guard adds a file there.

Never edit the golden vectors or `expected.json` by hand
([docs/golden-vectors.md](docs/golden-vectors.md)).

## Shared lists

Never grow a shared list that several pull requests edit at once; add one
file per entry (as the guards and ADRs do). `CHANGELOG.md` is edited only by
the pull request that bumps the version.

## Dependencies

Before adding or upgrading any package or GitHub Action, vet it: open the
upstream project's own repository or documentation and use the install
instruction published there; check the registry's verified publisher; use
the current release; pin Actions to a full commit SHA. Record the review in
[docs/dependencies.md](docs/dependencies.md). Runtime dependencies stay
minimal: the no-network guard allows exactly `crypto` and `cryptography`,
and changing that needs an ADR.

## Review and merge

A pull request merges only when CI is green, someone other than the author
(a person, or an independent review agent that did not write it) has
reviewed it, and the owner has said to merge it. Releases follow
[docs/release.md](docs/release.md); never create tags or releases by hand
unless the runbook says so.

## Issues and triage

Issues live in GitHub Issues; use the `gh` CLI
([docs/agents/issue-tracker.md](docs/agents/issue-tracker.md)). Labels:
[docs/agents/triage-labels.md](docs/agents/triage-labels.md).

## Tests

How to run them and in which order: [docs/agents/test-flow.md](docs/agents/test-flow.md).

## Run economy (for agents)

Keep runs small: this is a fast, pure-Dart project (`dart test` takes
seconds). Do not start long background jobs; do not poll. Use a small model
for mechanical edits and a careful one for anything touching the check
algorithm or cryptography.
