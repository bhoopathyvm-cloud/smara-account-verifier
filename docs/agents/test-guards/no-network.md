# No network

**Where:** `test/no_network_test.dart`

**Catches:** A dependency or code change that makes the tool open a connection (update check, telemetry, a networking package).

**What it checks:** No source in `lib/` or `bin/` names a networking or process API; runtime dependencies are exactly `crypto` and `cryptography`; all vectors run through the command line with sockets, server binds and HTTP clients switched off.
