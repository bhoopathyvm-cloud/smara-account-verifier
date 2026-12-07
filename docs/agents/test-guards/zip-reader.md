# Zip reader

**Where:** `test/zip_reader_test.dart`

**Catches:** An accountant export re-zipped by another tool (deflate) becoming unreadable, or an encrypted or unknown ZIP being half-read.

**What it checks:** Stored and deflated members are read; encrypted members and unknown methods are refused as unreadable.
