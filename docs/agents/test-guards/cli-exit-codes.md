# Cli exit codes

**Where:** `test/cli_test.dart`

**Catches:** A script that relies on exit codes treating an unreadable file as tampered or passed; a report that stops naming the first broken entry.

**What it checks:** Exit codes 0, 1 and 2 for passed, failed and unreadable inputs (missing file, not JSON, newer format, bad hex, truncated ZIP, wrong arguments); the report and `--json` content; the version matches `pubspec.yaml`; the worked examples give the documented results.
