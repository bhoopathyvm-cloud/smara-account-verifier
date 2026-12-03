# Context and glossary

The words this repository uses, and what they mean here.

- **Smara Account**: a personal and small-business bookkeeping app. Its
  books are double-entry: every entry has postings that sum to zero.
- **Books**: one set of accounts and entries the app keeps.
- **Entry** (journal entry): one recorded transaction: a date, a
  description, postings, and the integrity fields below.
- **Posting**: one line of an entry: an account and a signed amount in the
  currency's smallest unit (`amountMinor`).
- **Hash** (entry hash): SHA-256 of an entry's canonical bytes
  (docs/spec/check-algorithm.md, section 1). A fingerprint of its content.
- **Previous hash**: the hash of the entry before it on the same chain;
  32 zero bytes (genesis) for the first one.
- **Chain**: the entries one signing identity signed, in device chain
  sequence order, each linking to the previous one.
- **Device chain sequence**: the order number of an entry on its device.
- **Signature**: an Ed25519 signature over the entry hash, made with a
  private key that never leaves the device.
- **Signing identity** (identity): one device's key pair, named by an id.
  The export carries only the public key.
- **Continuation**: the books restored from a backup on a new device; the
  new identity continues the old one's chain.
- **Key fingerprint**: SHA-256 of a 32-byte public key, shown in groups of
  four hex characters, for comparing keys out of band.
- **Break**: the first entry on a chain that fails a check
  (`hashMismatch`, `chainLinkBroken`, `signatureInvalid`).
- **Excluded after break**: later entries on the same chain that build on a
  broken entry and so cannot be trusted.
- **Re-anchoring**: the app records new entries after a break on top of the
  last verified entry; those can verify again.
- **Conflict link**: a remembered reversal another linked device signed for
  the same expense, which later entries may link through.
- **Partial copy**: a household member's copy that leaves out entries outside
  their scope on purpose.
- **Ledger chain export** (verifiable export): the JSON file
  `*.smara-chain.json` this tool checks.
- **Accountant export**: a ZIP with bills, `summary.csv`, `manifest.json`
  and `manifest.sig`.
- **Manifest**: `manifest.json`, the signed list of bill files and their
  SHA-256 fingerprints; `manifest.sig` is its signature.
- **Golden vectors**: sample exports with the verdict the app gives them
  (docs/golden-vectors.md).
- **Verdict**: the result for one entry or bill, and PASSED/FAILED for the
  file, with exit code 0, 1 or 2.
