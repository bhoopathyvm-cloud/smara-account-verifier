# Golden vector parity

**Where:** `test/golden_vectors_test.dart`

**Catches:** A check that drifted from the app: a tampered export passing here while the app flags it, or the reverse; a different first break.

**What it checks:** Every golden vector gives exactly the verdict in `test/vectors/expected.json` (per entry, first break, per bill), and the exit code is 0 for intact and 1 for tampered vectors.
