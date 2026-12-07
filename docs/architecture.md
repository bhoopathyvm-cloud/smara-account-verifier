# Architecture

A small, pure-Dart command-line program. One input file in, one report out,
one exit code. Nothing else.

## Data flow

```text
file path
   |
   v
cli.dart ........ reads the one file (dart:io File), parses arguments
   |
   v
verify.dart ..... ZIP?  --yes--> zip_reader.dart (stored + deflate, in memory)
   |                                 |
   |               *.smara-chain.json|        manifest.json + manifest.sig
   v                                 v                 v
ledger_export.dart (parse, strict)   ...      manifest_check.dart
   |                                               |
   v                                               |
chain_check.dart -- canonical.dart (hash input)    |
   |                \                              |
   |                 crypto_primitives.dart (SHA-256, Ed25519)
   v                                               v
VerificationReport (chain result, manifest result)
   |
   v
report.dart ..... console text or --json; exit code 0 / 1 / 2
```

## Modules and seams

| Module | Responsibility | Depends on |
|--------|----------------|-----------|
| `bin/smara_verify.dart` | entry point; sets the exit code | `cli.dart` |
| `lib/src/cli.dart` | arguments, reading the file, unreadable-file handling | `verify`, `report` |
| `lib/src/verify.dart` | detects the input kind and runs the checks | checks, parsers |
| `lib/src/ledger_export.dart` | strict parser of the ledger chain export; `UnreadableInput` | `bytes` |
| `lib/src/canonical.dart` | the exact hash input bytes | — |
| `lib/src/chain_check.dart` | the chain walk; verdict per entry; first break | `canonical`, `crypto_primitives` |
| `lib/src/manifest_check.dart` | manifest signature and bill fingerprints | `crypto_primitives` |
| `lib/src/zip_reader.dart` | reads ZIP members into memory | `dart:io` ZLibDecoder only |
| `lib/src/crypto_primitives.dart` | the only crypto imports | `crypto`, `cryptography` |
| `lib/src/report.dart` | words, JSON, exit codes | results |

The checks are pure functions of their inputs: they take bytes or parsed
objects and return results. Only `cli.dart` touches the file system, and
only to read one file. Tests call the checks directly and through
`runCli`.

## Deliberately not done

- **No network.** No sockets, HTTP, DNS or update checks. Enforced by
  `test/no_network_test.dart` (a source scan, a dependency allow-list and a
  run with every network API switched off).
- **No telemetry.** No usage data, crash reports or "phone home".
- **No writing.** The tool writes no file and changes nothing; it does not
  unpack the ZIP to disk.
- **No trust decisions about keys.** It reports key fingerprints; deciding
  whether a key is the owner's is left to the person, out of band.
- **No GUI.** Command line first ([ADR 0001](adr/0001-dart-command-line-tool.md)).
- **No reading of encrypted backups** (the app's "Books Copy"): they need the
  owner's passphrase and are not meant for third parties.

## Relation to the app

The check is a faithful re-implementation of the app's own chain check, kept
in step by the golden vectors, not by shared code: the app's code is not
published. When the app changes the format, it bumps `formatVersion` and
delivers new vectors ([docs/golden-vectors.md](golden-vectors.md)).
