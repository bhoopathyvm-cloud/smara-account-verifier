# Independent crypto cross check

**Where:** `test/independent_crosscheck_test.dart`

**Catches:** A SHA-256 or Ed25519 bug shared by the code under test and its own library (the tool agreeing with itself while both are wrong).

**What it checks:** OpenSSL recomputes every hash of the valid vectors and verifies their signatures and the manifest signature, and rejects the swapped signature and the wrong key. Skipped without OpenSSL 3 (macOS); runs in CI.
