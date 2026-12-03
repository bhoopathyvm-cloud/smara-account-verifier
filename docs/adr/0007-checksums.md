# ADR 0007: SHA-256 checksums with every release

Status: accepted (2026-12-03). Owner may overrule; see docs/decisions.md.

## Decision

Every release carries `SHA256SUMS` covering every archive; the README tells people how to check it on each system.

## Context

Without code signing, checksums are the way to confirm a download is the one CI built. They cost nothing.

## Consequences

Checksums prove integrity against the release page, not the publisher's identity; signing (ADR 0008) would add that. Build provenance attestations are a possible later addition.
