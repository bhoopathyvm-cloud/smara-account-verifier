## ADDED Requirements

### Requirement: Ledger chain check
The tool SHALL recompute every entry's SHA-256 hash from its canonical bytes,
check every previous-hash link per signing identity, and verify every
Ed25519 signature over the entry hash with the identity's public key, as
specified in docs/spec/check-algorithm.md, and SHALL give the same verdict
as the Smara Account app on every golden vector.

#### Scenario: Intact export passes
- **WHEN** the tool checks an export the app verifies in full
- **THEN** every entry is `verified`, the report says PASSED, and the exit code is 0

#### Scenario: Changed entry
- **WHEN** an entry's content was changed after it was signed
- **THEN** that entry is `hashMismatch`, it is reported as the first break, later entries on the same chain are `excludedAfterBreak`, and the exit code is 1

#### Scenario: Removed entry
- **WHEN** an entry was removed from the middle of a chain
- **THEN** the entry after the gap is `chainLinkBroken` and reported as the first break, and the exit code is 1

#### Scenario: Swapped signature or wrong key
- **WHEN** an entry carries another entry's signature, or the identity's public key was replaced
- **THEN** the first such entry is `signatureInvalid`, and the exit code is 1

#### Scenario: Re-anchored entry after a break
- **WHEN** an entry after a break links to the last verified entry
- **THEN** it is checked normally and can be `verified`

#### Scenario: Several identities
- **WHEN** the books were continued on a new device or used on linked devices
- **THEN** each identity's chain is checked on its own, and a continuing identity's first entry links to the continued identity's last verified entry

### Requirement: Accountant export check
The tool SHALL verify `manifest.sig` over the exact bytes of
`manifest.json` with the public key inside it, then each listed bill's
SHA-256 against the file in the ZIP.

#### Scenario: Bill changed
- **WHEN** a bill file differs from its signed fingerprint
- **THEN** the report names that bill as changed, and the exit code is 1

#### Scenario: Manifest changed
- **WHEN** `manifest.json` was edited after it was signed
- **THEN** the report says the signature is not valid, and the exit code is 1

### Requirement: Command line and exit codes
The tool SHALL take one input path and an optional `--json`, print a report
in plain words (or JSON), and exit with 0 when every check passed, 1 when a
check failed, and 2 when the file could not be read or the command was
wrong.

#### Scenario: Unreadable file
- **WHEN** the file is missing, not an export, of a newer format version, or a damaged ZIP
- **THEN** nothing is checked, the report says the file could not be read, and the exit code is 2

#### Scenario: Machine-readable result
- **WHEN** `--json` is given
- **THEN** the output is JSON with `passed`, `exitCode`, every entry's verdict, the first break and the key fingerprints

### Requirement: Offline and private
The tool SHALL NOT open any network connection, send telemetry, or write
files.

#### Scenario: Networking switched off
- **WHEN** every golden vector is checked with sockets and HTTP clients made to fail
- **THEN** no network access is attempted and every verdict is still produced

### Requirement: Releases
CI SHALL build binaries for macOS (arm64, x64), Windows (x64) and Linux (x64,
arm64) on every pull request, and on a push to `main` SHALL publish a GitHub
Release `v<version>` with those binaries and `SHA256SUMS` only when that tag
does not exist yet.

#### Scenario: Merge without a version bump
- **WHEN** a merge to `main` keeps a version that already has a tag
- **THEN** no release is published
