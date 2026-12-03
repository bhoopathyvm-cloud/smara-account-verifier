# Handover

Status on 2026-12-03, for whoever continues this work.

## Purpose

`smara-verify` lets anyone check, offline and without the Smara Account app,
that exported books were not changed after the fact: each entry's SHA-256
hash, the hash chain, each Ed25519 signature, and an accountant export's
signed list of bills. It reports the first broken entry and what follows
from it, with exit codes 0 (passed), 1 (failed) and 2 (unreadable).

## Done

- Checks: ledger chain (including re-anchoring after a break, several signing
  identities, continuation after a restore, conflict links, partial copies)
  and accountant export (manifest signature, bill fingerprints). ZIP reading
  in memory (stored and deflate).
- Command line with console report and `--json`.
- Tests: golden-vector parity with the app (6 chain and 3 accountant
  vectors), OpenSSL cross-check, no-network proof, exit codes, ZIP reader,
  guard documentation. All pass locally on macOS (the OpenSSL test is skipped
  there and runs in CI).
- CI: secrets scan, format, analyze, test, five builds with a smoke test,
  automatic release on `main` for a new version.
- Documentation: README for auditors, specification (docs/spec/),
  architecture, ADRs, decision log, dependency review, release runbook,
  golden vectors, conventions (AGENTS.md), SECURITY.md, CONTRIBUTING.md.

## Not done yet

- The first CI run on GitHub's runners (Windows, Linux arm64, macOS Intel,
  and the release job) has not happened; it runs on the first pull request
  and the first merge. See docs/release.md, "What could not be tested".
- Release v0.1.0: published automatically when the first pull request is
  merged.
- The app's "Export for independent check" button is implemented in the app
  but not yet released; until then only accountant exports exist in the
  wild.
- README translations (German, French, Italian, Spanish).
- A clean-machine walk-through of the README by someone who did not write it.
- Code signing and notarisation (ADR 0008).
- The security contact in SECURITY.md.

## Build, test, release

```sh
git config core.hooksPath tool/git-hooks
dart pub get
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
dart test
tool/build_release.sh macos-arm64          # host platform only
tool/smoke_test_binary.sh dist/smara-verify-v0.1.0-macos-arm64
```

Release: bump `version:` in `pubspec.yaml` and `lib/src/version.dart`, add a
`CHANGELOG.md` line, merge; CI publishes `v<version>` (docs/release.md).

## Open decisions (owner)

- Which app plans offer the export (default: all).
- Security contact address.
- Code signing accounts (Apple Developer ID, Windows Authenticode).
- Whether the app shows the signing key fingerprint, so owners can give it to
  their accountant for the "who signed" check.

## Facts a maintainer needs (copied here so nothing depends on the app's code)

- The app hashes the canonical bytes in docs/spec/check-algorithm.md and
  signs the 32-byte hash with Ed25519. Apple devices make randomised
  signatures: verify, never compare signature bytes.
- The app's export format is `smara-ledger-chain`, version 1. Any change of
  meaning gets a new version and new golden vectors from the app's
  maintainers.
- The app's verifier walks identities in id order (a continuing identity
  after the one it continues) and reports the first break in that order.
- The accountant export's `manifest.json` is compact JSON with sorted keys;
  the signature covers its exact bytes.
