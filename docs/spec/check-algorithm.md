# Check algorithm

What the Smara Account app checks, written so that anyone can re-implement
it from this page and the [input formats](verifiable-export-format.md).
This tool implements it in `lib/src/chain_check.dart`,
`lib/src/canonical.dart` and `lib/src/manifest_check.dart`. The golden
vectors (see [../golden-vectors.md](../golden-vectors.md)) carry the verdict
the app's own code gives each sample; an implementation is correct when it
gives the same verdicts.

## 1. Hash input (canonical bytes of one entry)

Concatenate, with one zero byte (`0x00`) between fields:

1. `previousEntryHash`: the 32 raw bytes (decoded from hex);
2. `id`, UTF-8;
3. `deviceChainSequence` in decimal (ASCII digits, no sign, no padding);
4. `transactionDate`, UTF-8 (as in the file, `YYYY-MM-DD`);
5. `recordedAt`, UTF-8, exactly the text in the file (the app writes UTC in
   the form `2026-01-05T09:30:00.000Z`; microseconds appear only when not
   zero);
6. `description`, UTF-8, or nothing when `null`;
7. `reversesEntryId`, UTF-8, or nothing when `null`;
8. `signedByIdentityId`, UTF-8;

then, for each posting sorted by `lineNumber` ascending: a zero byte, the
`accountId` (UTF-8), a zero byte, `amountMinor` in decimal (with `-` for a
negative amount). There is no trailing zero byte. `lineNumber` itself,
`migratedFromEntryId`, account names and `exportedAt` are not hashed.

The SHA-256 of these bytes is the entry's hash. The zero byte never occurs in
the identifiers and dates, so two different entries cannot produce the same
bytes by moving a field boundary.

## 2. Signature

Ed25519 (RFC 8032, pure, no pre-hash, no context) over the 32-byte hash, not
over the canonical bytes, with the 32-byte public key of the identity named
in `signedByIdentityId`. Verify; never compare signature bytes: Apple
devices make randomised signatures, so the same entry can have several valid
signatures. A key or signature of the wrong length is a failed signature.

## 3. Genesis

The first entry of every chain has `previousEntryHash` = 32 zero bytes.

## 4. The walk

1. Sort entries by `deviceChainSequence` ascending and group them by
   `signedByIdentityId`. Each identity is its own chain.
2. Walk the identities in ascending `identityId` order, except that an
   identity whose `continuesIdentityId` names another identity is walked
   after that one. (Implementation note: the app sorts with a comparator that
   returns "after" when `a` continues `b`, "before" when `b` continues `a`,
   and otherwise compares the ids. This only matters for which break is
   reported first.)
3. Set the expected previous hash to genesis; for a continuing identity, to
   the last verified hash of the identity it continues (genesis when that has
   none).
4. For each entry of the chain, in order:
   1. **Link.** The required previous hash is genesis when the entry has a
      `migratedFromEntryId`, otherwise the expected previous hash. If
      `previousEntryHash` is not equal to it, try the conflict links (section
      5). If still not linked and the file is not a partial copy, the entry
      is `chainLinkBroken` (a break), except when the conflict-link search hit
      its limit: then only this entry is `chainLinkBroken` and the chain is
      not broken.
   2. **Hash.** Recompute the hash (section 1). If it differs from
      `entryHash`: `hashMismatch` (a break).
   3. **Key.** If no identity with that id is listed: `signatureInvalid`
      (a break).
   4. **Signature.** If Ed25519 verification of `signature` over the
      recomputed hash fails: `signatureInvalid` (a break).
   5. Otherwise the entry is `verified`, and its hash becomes the expected
      previous hash.
5. **After a break**, each later entry of the same chain is
   `excludedAfterBreak`, unless it has no `migratedFromEntryId` and its
   `previousEntryHash` equals the last verified hash (the expected previous
   hash, unchanged by the break). The app records new entries after a break
   on top of the last verified entry; such an entry ends the break and is
   checked by step 4 as usual.
6. The **first break** reported is the first break met in this walk order.
   The file passes when there is no break.

## 5. Conflict links

When two linked devices reverse the same expense, the app keeps its own
reversal and remembers the other device's (identity, sequence, entry hash,
previous hash) as a conflict link. A link check that fails directly searches,
breadth first, from the required previous hash along links of the same
identity (from a link's `previousHash` to its `entryHash`) for the entry's
`previousEntryHash`. Each link examined counts one step; after 4096 steps the
search stops with "limit".

## 6. Verdict words

| Verdict | Meaning in the report |
|---------|----------------------|
| `verified` | content, link and signature check out |
| `hashMismatch` | the entry was changed after it was signed |
| `chainLinkBroken` | the entry does not follow the entry before it: an entry was removed, added or moved |
| `signatureInvalid` | the signature does not match the signing key listed for it, or the key is missing |
| `excludedAfterBreak` | comes after a break on the same chain, so it cannot be trusted |

## 7. Accountant export

1. Read `manifest.json` (raw bytes) and `manifest.sig` (Base64, surrounding
   whitespace ignored).
2. Verify the Ed25519 signature over the exact bytes of `manifest.json`
   with `exportingDevicePublicKey`. Do not re-serialise the JSON.
3. For each item, in order: `missing` when the ZIP has no member with that
   `fileName`; `matches` when the hex SHA-256 of the member's bytes equals
   `sha256` (case-insensitive); otherwise `changed`.
4. The export passes when the signature is valid and every item matches.
   Files the manifest does not list (other than `summary.csv`) are reported
   for information; the manifest signs bills only.

## 8. What the outside check does not repeat

The app also rebuilds its own verification cache, stores the last trusted
entry per identity and records an "integrity event" when it finds a new
break. None of that changes the verdicts above.
