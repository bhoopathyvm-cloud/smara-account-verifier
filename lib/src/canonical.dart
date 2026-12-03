import 'dart:convert';
import 'dart:typed_data';

import 'ledger_export.dart';

/// The bytes the app hashes for one entry (docs/spec/check-algorithm.md,
/// "Hash input"): the fields below separated by one zero byte, then for
/// each posting in line-number order a zero byte, the account id, a zero
/// byte and the amount in decimal. No trailing separator.
Uint8List canonicalEntryBytes(LedgerEntry entry) {
  const separator = 0;
  final postings = [...entry.postings]
    ..sort((a, b) => a.lineNumber.compareTo(b.lineNumber));
  final builder = BytesBuilder()
    ..add(entry.previousEntryHash)
    ..addByte(separator)
    ..add(utf8.encode(entry.id))
    ..addByte(separator)
    ..add(utf8.encode(entry.deviceChainSequence.toString()))
    ..addByte(separator)
    ..add(utf8.encode(entry.transactionDate))
    ..addByte(separator)
    ..add(utf8.encode(entry.recordedAt))
    ..addByte(separator)
    ..add(utf8.encode(entry.description ?? ''))
    ..addByte(separator)
    ..add(utf8.encode(entry.reversesEntryId ?? ''))
    ..addByte(separator)
    ..add(utf8.encode(entry.signedByIdentityId));
  for (final posting in postings) {
    builder
      ..addByte(separator)
      ..add(utf8.encode(posting.accountId))
      ..addByte(separator)
      ..add(utf8.encode(posting.amountMinor.toString()));
  }
  return builder.toBytes();
}
