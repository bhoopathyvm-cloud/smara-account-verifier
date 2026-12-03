# ADR 0002: Input is the verifiable export

Status: accepted (2026-12-03). Owner may overrule; see docs/decisions.md.

## Decision

The inputs are the app's ledger chain export (`*.smara-chain.json`, format version 1) and the accountant export ZIP (`manifest.json` + `manifest.sig` + bills). The CSV export's "Verified" column and the encrypted backup ("Books Copy") are not inputs.

## Context

The CSV column is a flag the app writes; it carries no hash, signature or key, so nobody outside the app can re-check it. The backup is encrypted with the owner's passphrase and is not for third parties. The chain export carries exactly what a re-check needs: content, hashes, links, signatures and public keys, never a private key.

## Consequences

The format is public and versioned (docs/spec/). A new `formatVersion` needs a new tool version; an unknown version is refused as unreadable, never guessed. The app's maintainers deliver golden vectors with every format change.
