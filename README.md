# smara-account-verifier

A free, open-source tool that checks whether books exported from the
**Smara Account** app were changed after the fact. It is meant for an
accountant, an auditor or a tax authority who has received an export file
and does not use, or trust, the app itself. It runs offline on macOS, Windows
and Linux.

You do not need to know Smara Account to use it. This page tells you, in
order: what the tool checks, how to get the file, how to install the tool,
how to run it, how to read the result, and what to do when a check fails.

## 1. What it checks, and what it does not prove

Smara Account signs every entry in the books when it is recorded. Each entry
carries a fingerprint (a SHA-256 hash) of its content and of the entry before
it, and a digital signature (Ed25519) made with a key that never leaves the
owner's device. The tool repeats the app's own checks from the exported file
alone:

- **Nothing was changed afterwards.** It recomputes each entry's fingerprint
  from its content and compares it with the one that was signed.
- **Nothing was removed or moved.** Each entry must point to the entry before
  it; a gap or a different order breaks the chain.
- **Who signed.** Each signature must match the public key listed for it. The
  report shows a fingerprint of each key.
- **Bills.** For an accountant export, the signed list of bills
  (`manifest.json` with its signature `manifest.sig`) must be intact, and
  every bill file must still match its fingerprint in that list.

It does **not** prove:

- that the books are complete: an export can leave out the newest entries,
  or entries the owner never recorded;
- that the entries are true: a signed entry can still be wrong;
- that a key belongs to a particular person: the file carries the public
  keys. Ask the owner for their key fingerprint through another channel and
  compare it with the one in the report.

## 2. Get the file to check

Ask the book owner for one of these, made in the Smara Account app:

| File | Where in the app | Checks |
|------|------------------|--------|
| `books.smara-chain.json` (ledger chain export) | Register, **Export for independent check** | all entries, their chain and signatures |
| Accountant export ZIP | Accountant export, choose the period, **Export** | the signed list of bills and every bill file |

The ledger chain export holds every entry of the open books with its
signature and the public keys, never a private key or a password. It is not
encrypted: it holds descriptions and amounts in readable form.

Status: the accountant export exists in the app today. The **Export for
independent check** button is in review and arrives with a coming app
version; until then only the accountant export can be checked.

## 3. Download the tool

Pick one way.

**A. Ready-made program.** Open the
[Releases page](https://github.com/bhoopathyvm-cloud/smara-account-verifier/releases),
download the archive for your system and `SHA256SUMS`:

| System | File |
|--------|------|
| macOS, Apple silicon (M1 and later) | `smara-verify-vX.Y.Z-macos-arm64.tar.gz` |
| macOS, Intel | `smara-verify-vX.Y.Z-macos-x64.tar.gz` |
| Windows (64-bit) | `smara-verify-vX.Y.Z-windows-x64.zip` |
| Linux (64-bit PC) | `smara-verify-vX.Y.Z-linux-x64.tar.gz` |
| Linux (ARM 64-bit) | `smara-verify-vX.Y.Z-linux-arm64.tar.gz` |

Check the download before you open it. The result must equal the line for
that file in `SHA256SUMS`:

```sh
# macOS
shasum -a 256 smara-verify-vX.Y.Z-macos-arm64.tar.gz
# Linux
sha256sum smara-verify-vX.Y.Z-linux-x64.tar.gz
# Windows (PowerShell)
Get-FileHash smara-verify-vX.Y.Z-windows-x64.zip -Algorithm SHA256
```

Then unpack it (double-click, or `tar -xzf <file>`).

The programs are **not signed** with an Apple or Microsoft certificate yet.
macOS will say the program "cannot be opened because the developer cannot be
verified", and Windows SmartScreen may say it "protected your PC". After you
have compared the checksum:

- macOS: in Terminal, run `xattr -d com.apple.quarantine smara-verify` in the
  unpacked folder, or right-click the program, choose **Open**, then
  **Open** again.
- Windows: choose **More info**, then **Run anyway**.

If your organisation does not allow unsigned programs, use way B.

**B. From the source, with Dart.** Install the
[Dart SDK](https://dart.dev/get-dart) (3.6 or later), then:

```sh
dart pub global activate --source git https://github.com/bhoopathyvm-cloud/smara-account-verifier
smara-verify --version
```

This builds the tool from the published source on your own machine.

## 4. Run it

```sh
smara-verify <file>
smara-verify <file> --json      # machine-readable result
```

On Windows, write `smara-verify.exe`. Give the path of the file you received.

### Worked example

The `example/` folder holds sample files made with test keys (no real data).
From the folder where you unpacked or cloned the tool:

```sh
smara-verify example/sample-books.smara-chain.json
```

```text
Smara Account verifier 0.1.0
File: example/sample-books.smara-chain.json

Ledger chain (exported 2026-02-01T12:00:00.000Z)
  PASSED: 4 entries, 4 verified.
  Signing keys (compare the fingerprint with the book owner):
    identity-a-golden: 4 entries
      fingerprint 65b6 0673 d6ed 884b f01c 2c22 2d82 ada0 740f 29ac 3355 d6a9 25c8 1f17 f47a 27b8

RESULT: PASSED - every check passed (exit code 0).
This check ran offline. Nothing was sent anywhere.
```

The same books, with the text of the second entry changed after it was
signed:

```sh
smara-verify example/sample-books-changed.smara-chain.json
```

```text
Ledger chain (exported 2026-02-01T12:00:00.000Z)
  FAILED: 4 entries, 1 verified.
  First break: entry entry-2 (2026-01-08, "Groceries (edited)")
    Reason: the entry was changed after it was signed (its hash does not match).
    What follows: entries before it on the same chain are unaffected; 2 later entries on that chain cannot be trusted.
...
RESULT: FAILED - at least one check failed (exit code 1).
```

And an accountant export: `smara-verify example/sample-accountant-export.zip`.

## 5. Read the result

- **PASSED**: every entry (or every bill) is exactly as it was signed.
- **FAILED**: the report names the **first broken entry** and why:
  - *changed after it was signed*: its content differs from what was signed;
  - *does not follow the entry before it*: an entry before it was removed,
    added or moved;
  - *signature does not match*: it was not signed by the key listed for it,
    or the key was replaced.
- Entries **before** the first break are still trustworthy. Entries **after**
  it on the same chain cannot be trusted, because they build on the broken
  one. (The app records new entries after a break on top of the last good
  entry; such entries are checked normally and can pass again.)
- Books used on several linked devices have one chain per device; a break on
  one does not affect the others.

Exit codes, for scripts:

| Code | Meaning |
|------|---------|
| 0 | every check passed |
| 1 | at least one check failed |
| 2 | the file could not be read (or the command was wrong); nothing was checked |

`--json` prints the same result as JSON (`passed`, `exitCode`, the verdict
for every entry, the first break, the key fingerprints).

## 6. When a check fails or the file cannot be read

- **Failed check**: do not rely on the entries the report marks. Ask the book
  owner to explain the change; the app shows the same break on their side.
  Keep the file you received unchanged as evidence.
- **Could not read the file** (exit code 2): the file is damaged, is not one
  of the two exports above, or comes from a newer app version. Ask for a new
  export, and use the latest version of this tool.
- **A fingerprint that does not match** the one the owner gave you: treat the
  whole file as not signed by them.

## 7. Offline and private

The tool reads the one file you name and prints a report. It opens no network
connection, sends nothing anywhere, collects no usage data and writes no
files. A test in this repository proves it on every change
(`test/no_network_test.dart`).

## 8. Licence and problems

MIT licence (see `LICENSE`). Report a problem or a question in
[Issues](https://github.com/bhoopathyvm-cloud/smara-account-verifier/issues);
report a security problem privately as described in `SECURITY.md`.

For developers: the exact file format and check algorithm are in
[`docs/spec/`](docs/spec/), the design in
[`docs/architecture.md`](docs/architecture.md), and how to work on this
repository in [`AGENTS.md`](AGENTS.md).

Translations of this page (German, French, Italian, Spanish) will follow.
