# Dependency review

Every package and every GitHub Action is reviewed here before it is added
(AGENTS.md, "Dependencies"). The rule: follow the link from the upstream
project to the install instruction, never from a search result to a project;
check the registry's verified publisher; use the current release. Reviewed
2026-12-03.

## Runtime packages (shipped in the binary)

| Package | Version | Publisher (pub.dev verified) | Upstream | Why | Notes |
|---------|---------|------------------------------|----------|-----|-------|
| `crypto` | 3.0.8 | dart.dev | github.com/dart-lang/core (pkgs/crypto) | SHA-256 | Dart team. No I/O. |
| `cryptography` | 2.9.0 | dint.dev | github.com/dint-dev/cryptography | Ed25519 verification (pure Dart) | Upstream README documents `cryptography: ^2.9.0`; maintained (last push 2025-11). Used only through `Ed25519()` in `lib/src/crypto_primitives.dart`, which resolves to the pure-Dart implementation in a command-line program. |
| `collection`, `ffi`, `meta`, `typed_data` | 1.19.1, 2.2.0, 1.19.0, 1.4.0 | dart.dev | github.com/dart-lang | transitive, via `cryptography` | `ffi` is a dependency of `cryptography`; the pure-Dart path used here does not call native code. |

`test/no_network_test.dart` fails if `dependencies:` in `pubspec.yaml`
names anything but `crypto` and `cryptography`. The lockfile is committed
and CI installs with `--enforce-lockfile`.

## Development packages (tests only, not shipped)

| Package | Publisher | Why |
|---------|-----------|-----|
| `test` | dart.dev | test runner |
| `lints` | dart.dev | analysis rules |

## GitHub Actions (pinned to full commit SHAs)

| Action | Version | Commit | Upstream | Why |
|--------|---------|--------|----------|-----|
| `actions/checkout` | v7.0.1 | `3d3c42e5aac5ba805825da76410c181273ba90b1` | github.com/actions/checkout | check out the code (`persist-credentials: false`) |
| `dart-lang/setup-dart` | v1.8.2 | `2286a0c042b44434fe26d292bbce8d34f7ec662b` | github.com/dart-lang/setup-dart (Dart team) | install the pinned Dart SDK |
| `actions/upload-artifact` | v7.0.2 | `cf430e030ddbb5b0abf93d22962f4752f3646cd9` | github.com/actions/upload-artifact | pass binaries to the release job |
| `actions/download-artifact` | v8.0.2 | `9000827ccba6bdab643e8b6fd33ac0654aef8333` | github.com/actions/download-artifact | collect binaries in the release job |

Releases are created with the GitHub CLI (`gh`) that is preinstalled on
GitHub's runners, so no third-party release action is used.

## Tools used outside CI

- `actionlint` (github.com/rhysd/actionlint) to check workflow files locally.
- OpenSSL 3 for the independent cross-check test (preinstalled on GitHub's
  Ubuntu runners; on macOS the system LibreSSL has no Ed25519, so that test
  is skipped there and runs in CI).

## Updating

Bump one dependency per pull request, re-run this review for it, update the
table and the lockfile, and keep the golden vectors green.
