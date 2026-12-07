# ADR 0006: Binaries and automatic release on merge

Status: accepted (2026-12-03). Owner may overrule; see docs/decisions.md.

## Decision

GitHub Actions builds binaries for macOS (arm64, x64), Windows (x64) and Linux (x64, arm64) on every pull request. A push to `main` publishes a GitHub Release `v<version>` with those binaries and `SHA256SUMS`, but only when the version in `pubspec.yaml` has no tag yet.

## Context

The owner wants binaries in GitHub Releases and a release on every merge that carries a new version, with no manual steps. Tying the release to the `pubspec.yaml` version keeps versions deliberate: a merge without a version bump (docs, tests) makes no release.

## Consequences

Every action is pinned to a full commit SHA, the token is read-only except in the release job (`contents: write`), no secrets and no `pull_request_target` are used, and the release job runs only on pushes to `main`. A release cannot be made from a pull request. See docs/release.md for bumping, rollback and yanking.
