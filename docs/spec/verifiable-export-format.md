# Input formats

Two files written by the Smara Account app are inputs. This page is complete
enough to write another reader without the app or this tool. The checks are
in [check-algorithm.md](check-algorithm.md).

## 1. Ledger chain export, format version 1

One UTF-8 JSON file, suggested name `*.smara-chain.json`, saved from the
app's Register with **Export for independent check**. It holds every journal
entry of the open books.

```json
{
  "format": "smara-ledger-chain",
  "formatVersion": 1,
  "exportedAt": "2026-02-01T12:00:00.000Z",
  "hashAlgorithm": "SHA-256",
  "signatureAlgorithm": "Ed25519",
  "partialCopy": false,
  "identities": [
    {
      "identityId": "identity-a-golden",
      "publicKey": "<standard Base64 of the 32-byte Ed25519 public key>",
      "continuesIdentityId": null,
      "supersedesIdentityId": null
    }
  ],
  "accounts": [
    { "id": "account-bank-golden", "name": "Bank account", "type": "asset", "currency": "CHF" }
  ],
  "entries": [
    {
      "id": "entry-1",
      "signedByIdentityId": "identity-a-golden",
      "deviceChainSequence": 0,
      "transactionDate": "2026-01-05",
      "recordedAt": "2026-01-05T09:30:00.000Z",
      "description": "Salary January",
      "reversesEntryId": null,
      "migratedFromEntryId": null,
      "postings": [
        { "lineNumber": 1, "accountId": "account-bank-golden", "amountMinor": 500000 },
        { "lineNumber": 2, "accountId": "account-salary-golden", "amountMinor": -500000 }
      ],
      "previousEntryHash": "<64 hex characters>",
      "entryHash": "<64 hex characters>",
      "signature": "<standard Base64 of the 64-byte Ed25519 signature>"
    }
  ],
  "conflictLinks": [
    { "identityId": "…", "sequence": 12, "entryHash": "<hex>", "previousHash": "<hex>" }
  ]
}
```

### Fields

| Field | Meaning |
|-------|---------|
| `format`, `formatVersion` | Must be `smara-ledger-chain` and `1`. Anything else is unreadable; a reader does not guess. |
| `exportedAt` | When the file was written (UTC). Informational, not signed. |
| `partialCopy` | `true` for a household member's partial copy, where entries outside the member's scope are left out on purpose. Missing links are then not breaks. Version 1 of the app always writes `false`. |
| `identities[]` | Every signing identity of the books. One per device (and per restore). |
| `identities[].publicKey` | The identity's 32-byte Ed25519 public key (RFC 8032), Base64. |
| `identities[].continuesIdentityId` | Set when the books were restored from a backup on a new device: this identity's first entry links to the last verified entry of the identity it continues. |
| `identities[].supersedesIdentityId` | Set after a key loss: entries re-signed under the new identity start a new chain. |
| `accounts[]` | Account names, types and currencies, so a reader can make sense of postings. Informational, not signed. |
| `entries[]` | Every journal entry, written in ascending `deviceChainSequence` (a reader sorts anyway). |
| `entries[].recordedAt` | The recorded time exactly as it was hashed. Never parse and re-format it. |
| `entries[].description`, `reversesEntryId`, `migratedFromEntryId` | Text or `null`. |
| `entries[].postings[]` | Posting lines; `amountMinor` is an integer in the currency's smallest unit, positive for a debit. |
| `entries[].previousEntryHash`, `entryHash` | 32-byte SHA-256 values, lowercase hex (a reader also accepts upper case). |
| `entries[].signature` | Ed25519 signature over the 32-byte `entryHash`, Base64. |
| `conflictLinks[]` | Reversals another linked device signed for the same expense, remembered so later entries can link past them. |

Unknown extra fields are ignored, so a later addition does not break
version-1 readers. A change to the meaning of a field gets a new
`formatVersion`.

The file never holds a private key, a key seed or a password.

### Limits of version 1

- The file as a whole is not signed: leaving out the newest entries cannot be
  detected from the file alone.
- The public keys are in the file. Whoever must know who signed compares the
  key fingerprint (SHA-256 of the 32-byte public key) with one the owner
  gives through another channel.

## 2. Accountant export (ZIP)

A ZIP archive with:

- `summary.csv`: a readable list of the period's entries (not signed).
- `bills/<category>/<file>`: the bill files.
- `manifest.json`: UTF-8 JSON, keys sorted at every level, no extra
  whitespace. The signed bytes are exactly the file's bytes.
- `manifest.sig`: the Ed25519 signature of those bytes, standard Base64, no
  line breaks.

`manifest.json`:

```json
{"exportingDevicePublicKey":"<Base64, 32 bytes>","items":[{"entryDate":"2026-01-08","fileName":"bills/Groceries/2026-01-08_groceries_84.50_CHF.txt","sha256":"<hex>","storeTime":"2026-01-26T10:00:00.000Z"}],"periodId":"2026-01"}
```

| Field | Meaning |
|-------|---------|
| `exportingDevicePublicKey` | Public key of the device that made the export. |
| `items[].fileName` | Path of the bill inside the ZIP. |
| `items[].sha256` | Hex SHA-256 of the bill file's bytes. |
| `items[].storeTime`, `entryDate` | When the bill was stored, and the entry date. |
| `periodId` | The exported period, for example `2026-Q3` or `2026-01`. |

The app writes the ZIP with the "stored" method (no compression); this tool
also reads "deflate", for a ZIP re-packed by another program. A ZIP may also
hold one `*.smara-chain.json`; then both checks run.
