# Test flow

1. `dart pub get` (after any `pubspec.yaml` change: commit the lockfile).
2. `dart format --output=none --set-exit-if-changed .`
3. `dart analyze --fatal-infos`
4. `dart test` (seconds). One file: `dart test test/cli_test.dart`.
5. The OpenSSL cross-check needs OpenSSL 3 with Ed25519; on macOS it is
   skipped (system LibreSSL) and runs in CI on Linux.
6. Before a release-related change: `tool/build_release.sh <target>` on that
   platform, then `tool/smoke_test_binary.sh dist/<unpacked folder>`.
7. Workflow changes: `actionlint .github/workflows/*.yml`.

When a test fails, find the smallest failing case, fix the code (never the
guard or the vectors), and run the whole suite again.
