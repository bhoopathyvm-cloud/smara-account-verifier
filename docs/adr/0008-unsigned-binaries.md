# ADR 0008: Binaries are not code-signed (for now)

Status: accepted (2026-12-03). Owner may overrule; see docs/decisions.md.

## Decision

The first releases ship unsigned binaries: no Apple notarisation, no Windows Authenticode signature.

## Context

Signing needs the owner's Apple Developer and Windows signing accounts and keys in CI secrets. The first release should not wait for that, and this repository holds no secrets.

## Consequences

macOS Gatekeeper and Windows SmartScreen show warnings; the README explains the checksum check and how to open the program, and offers `dart pub global activate` (build from source) for organisations that block unsigned programs. Adding signing later is described in docs/release.md and needs the owner's accounts; keys are never pasted into chat or committed.
