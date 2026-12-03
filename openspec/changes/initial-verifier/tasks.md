## 1. Specification

- [x] 1.1 Input formats (docs/spec/verifiable-export-format.md) and check algorithm (docs/spec/check-algorithm.md), complete enough to re-implement
- [x] 1.2 Requirements and scenarios (specs/verifier/spec.md)
- [x] 1.3 ADRs and decision log (docs/adr/, docs/decisions.md)

## 2. Checks

- [x] 2.1 Ledger chain check: hashes, links, signatures, first break, re-anchoring, several identities, conflict links, partial copies
- [x] 2.2 Accountant export check: manifest signature, then every bill's SHA-256
- [x] 2.3 ZIP reader (stored and deflate, in memory)

## 3. Command line

- [x] 3.1 `smara-verify <file> [--json]`, `--help`, `--version`; exit codes 0, 1, 2
- [x] 3.2 No network, no telemetry, no writing; a test proves it

## 4. Tests

- [x] 4.1 Golden vectors from the app give the app's verdict (both directions)
- [x] 4.2 Independent SHA-256 and Ed25519 cross-check with OpenSSL
- [x] 4.3 Unreadable inputs, JSON output, worked examples

## 5. CI and release

- [x] 5.1 CI: secrets scan, format, analyze, test, build for five targets, smoke test each binary
- [x] 5.2 Release job: on `main`, version from `pubspec.yaml`, release only for a new tag, `SHA256SUMS`, generated notes
- [x] 5.3 Every package and action reviewed (docs/dependencies.md); actions pinned to SHAs
- [x] 5.4 First real CI run on GitHub green for all five targets (pull request #1, 2026-12-03)
- [ ] 5.5 Release v0.1.0 published by the merge, and its checksums checked against a download
- [ ] 5.6 Branch protection on `main` set by the owner (docs/release.md)

## 6. Documentation

- [x] 6.1 README for an accountant or auditor, with a worked example (example/)
- [x] 6.2 AGENTS.md, CONTEXT.md, architecture, golden vectors, release runbook, SECURITY.md, CONTRIBUTING.md, handover
- [ ] 6.3 README followed from a clean machine by someone who is not the author
- [ ] 6.4 Short German, French, Italian and Spanish README versions
- [ ] 6.5 Security contact in SECURITY.md set by the owner
