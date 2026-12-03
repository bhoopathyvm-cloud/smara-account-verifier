# Golden vectors

`test/vectors/` holds sample exports and `expected.json`, the verdict the
Smara Account app's **own** chain verifier gives each one. They are made by
the app's code (its real database, exporter and verifier) with two fixed
test keys that sign nothing else; no real data. This tool must give the same
verdict on every vector (`test/golden_vectors_test.dart`), in both
directions: what the app calls intact passes here, what it calls tampered
fails here.

The samples hold four entries (`entry-1` to `entry-4`) in one chain, signed
by `identity-a-golden`, unless stated.

| Vector | What was done | Expected verdict |
|--------|---------------|------------------|
| `valid.smara-chain.json` | nothing | PASSED, 4 verified |
| `changed-entry.smara-chain.json` | entry-2's description changed after signing | FAILED; first break entry-2 `hashMismatch`; entry-3 and entry-4 `excludedAfterBreak`; entry-1 verified |
| `removed-entry.smara-chain.json` | entry-2 deleted | FAILED; first break entry-3 `chainLinkBroken`; entry-4 `excludedAfterBreak` |
| `swapped-signature.smara-chain.json` | entries 2 and 3 carry each other's signature | FAILED; first break entry-2 `signatureInvalid`; 3 and 4 excluded |
| `wrong-key.smara-chain.json` | the identity's public key replaced by another key | FAILED; first break entry-1 `signatureInvalid`; 2 to 4 excluded |
| `valid-two-identities.smara-chain.json` | entries 3 and 4 signed by `identity-b-golden`, which continues A (a restore on a new device) | PASSED, 4 verified |
| `accountant-valid.zip` | an accountant export with two bills | PASSED |
| `accountant-bill-changed.zip` | one bill's bytes changed, manifest untouched | FAILED; signature valid; that bill `changed` |
| `accountant-manifest-changed.zip` | `manifest.json` edited after signing | FAILED; signature not valid |

`expected.json` has, per chain vector, `passed`, `firstBreakEntryId`,
`firstBreakReason` and the verdict of every entry; under `accountant`, per
ZIP, `passed`, `manifestSignatureValid` and the verdict of every bill.

## Updating the vectors

The vectors change only when the app's export format or check changes.
Then the app's maintainers regenerate them with the app's code and copy the
whole folder here in one pull request. Never edit a vector or
`expected.json` by hand to make a test pass (AGENTS.md, "Guards").

The test keys are derived from fixed seeds known to the app's test code;
they are test keys only and must never be trusted for anything.
