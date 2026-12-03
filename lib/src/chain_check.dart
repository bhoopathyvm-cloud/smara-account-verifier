import 'dart:typed_data';

import 'bytes.dart';
import 'canonical.dart';
import 'crypto_primitives.dart';
import 'ledger_export.dart';

/// The verdict on one entry. The names are the ones the app uses and the
/// JSON output prints.
enum EntryVerdict {
  /// Content, link and signature all check out.
  verified,

  /// The content was changed after it was signed.
  hashMismatch,

  /// The entry does not link to the entry before it: an entry was removed,
  /// added or moved.
  chainLinkBroken,

  /// The signature does not match the listed public key, or the key is
  /// missing.
  signatureInvalid,

  /// Comes after a break on the same chain, so it cannot be trusted.
  excludedAfterBreak,
}

/// Plain-words explanation of a verdict, for the console report.
String explainVerdict(EntryVerdict verdict) => switch (verdict) {
      EntryVerdict.verified => 'verified',
      EntryVerdict.hashMismatch =>
        'the entry was changed after it was signed (its hash does not match)',
      EntryVerdict.chainLinkBroken =>
        'the entry does not follow the entry before it: an entry was removed, '
            'added or moved',
      EntryVerdict.signatureInvalid =>
        'the signature does not match the signing key listed for it',
      EntryVerdict.excludedAfterBreak =>
        'comes after a break on the same chain, so it cannot be trusted',
    };

/// How many remembered conflict links one link search may follow.
const conflictLinkSafetyLimit = 4096;

/// The result of [checkLedgerChain].
class ChainCheckResult {
  const ChainCheckResult({
    required this.verdictByEntryId,
    required this.firstBreakEntryId,
    required this.firstBreakReason,
  });

  /// Every entry's verdict, in device chain sequence order.
  final Map<String, EntryVerdict> verdictByEntryId;
  final String? firstBreakEntryId;
  final EntryVerdict? firstBreakReason;

  bool get passed => firstBreakEntryId == null;

  /// The shape the golden vectors' `expected.json` uses.
  Map<String, Object?> toJson() => {
        'passed': passed,
        'firstBreakEntryId': firstBreakEntryId,
        'firstBreakReason': firstBreakReason?.name,
        'entries': {
          for (final MapEntry(:key, :value) in verdictByEntryId.entries)
            key: value.name,
        },
      };
}

/// Repeats the app's chain check on [export]
/// (docs/spec/check-algorithm.md). Pure: reads nothing but its arguments.
Future<ChainCheckResult> checkLedgerChain(
  LedgerExport export, {
  CryptoPrimitives crypto = const CryptoPrimitives(),
}) async {
  final entries = [...export.entries]
    ..sort((a, b) => a.deviceChainSequence.compareTo(b.deviceChainSequence));
  final publicKeyById = {
    for (final i in export.identities) i.identityId: i.publicKey,
  };
  final continuesById = {
    for (final i in export.identities) i.identityId: i.continuesIdentityId,
  };

  final verdicts = <String, EntryVerdict>{};
  String? firstBreakEntryId;
  EntryVerdict? firstBreakReason;

  final byIdentity = <String, List<LedgerEntry>>{};
  for (final entry in entries) {
    byIdentity.putIfAbsent(entry.signedByIdentityId, () => []).add(entry);
  }
  final lastVerifiedHashByIdentity = <String, Uint8List?>{};

  // Identity id order, except that a continuing identity follows the one
  // it continues.
  final identityOrder = byIdentity.keys.toList()
    ..sort((a, b) {
      if (continuesById[a] == b) return 1;
      if (continuesById[b] == a) return -1;
      return a.compareTo(b);
    });

  for (final identityId in identityOrder) {
    final chain = byIdentity[identityId]!;
    final continuedFrom = continuesById[identityId];
    var expectedPrevious = continuedFrom != null
        ? (lastVerifiedHashByIdentity[continuedFrom] ?? genesisPreviousHash)
        : genesisPreviousHash;
    Uint8List? lastVerified;
    var broken = false;
    final links = [
      for (final link in export.conflictLinks)
        if (link.identityId == identityId) link,
    ];

    void markBreak(LedgerEntry entry, EntryVerdict reason) {
      broken = true;
      verdicts[entry.id] = reason;
      firstBreakEntryId ??= entry.id;
      firstBreakReason ??= reason;
    }

    for (final entry in chain) {
      if (broken) {
        // Re-anchoring: after a break the app chains new entries onto the
        // last verified entry. Such an entry is checked normally; the
        // damaged tail stays excluded.
        final reanchors = entry.migratedFromEntryId == null &&
            bytesEqual(entry.previousEntryHash, expectedPrevious);
        if (!reanchors) {
          verdicts[entry.id] = EntryVerdict.excludedAfterBreak;
          continue;
        }
        broken = false;
      }

      // An entry migrated to a new identity after a key loss starts a new
      // chain at genesis.
      final requiredPrevious = entry.migratedFromEntryId != null
          ? genesisPreviousHash
          : expectedPrevious;
      final directLink = bytesEqual(entry.previousEntryHash, requiredPrevious);
      final bridge = directLink
          ? _Bridge.reached
          : _bridgeThroughConflictLinks(
              links,
              from: requiredPrevious,
              to: entry.previousEntryHash,
            );
      if (bridge != _Bridge.reached && !export.partialCopy) {
        if (bridge == _Bridge.safetyLimit) {
          // Refuse this one entry; the chain carries on unbroken.
          verdicts[entry.id] = EntryVerdict.chainLinkBroken;
          continue;
        }
        markBreak(entry, EntryVerdict.chainLinkBroken);
        continue;
      }

      final hash = crypto.sha256(canonicalEntryBytes(entry));
      if (!bytesEqual(hash, entry.entryHash)) {
        markBreak(entry, EntryVerdict.hashMismatch);
        continue;
      }
      final publicKey = publicKeyById[entry.signedByIdentityId];
      if (publicKey == null ||
          !await crypto.ed25519Verify(
            publicKey: publicKey,
            message: hash,
            signature: entry.signature,
          )) {
        markBreak(entry, EntryVerdict.signatureInvalid);
        continue;
      }
      verdicts[entry.id] = EntryVerdict.verified;
      expectedPrevious = hash;
      lastVerified = hash;
    }
    lastVerifiedHashByIdentity[identityId] = lastVerified;
  }

  return ChainCheckResult(
    verdictByEntryId: {for (final e in entries) e.id: verdicts[e.id]!},
    firstBreakEntryId: firstBreakEntryId,
    firstBreakReason: firstBreakReason,
  );
}

enum _Bridge { reached, notReached, safetyLimit }

/// Breadth-first search from [from] to [to] over remembered conflict links
/// (previous hash to entry hash), at most [conflictLinkSafetyLimit] steps.
_Bridge _bridgeThroughConflictLinks(
  List<ConflictLink> links, {
  required List<int> from,
  required List<int> to,
}) {
  if (bytesEqual(from, to)) return _Bridge.reached;
  final byPrevious = <String, List<ConflictLink>>{};
  for (final link in links) {
    byPrevious.putIfAbsent(hexOf(link.previousHash), () => []).add(link);
  }
  final visited = <String>{hexOf(from)};
  final queue = <List<int>>[from];
  var examined = 0;
  for (var head = 0; head < queue.length; head++) {
    final next = byPrevious[hexOf(queue[head])];
    if (next == null) continue;
    for (final link in next) {
      examined++;
      if (examined > conflictLinkSafetyLimit) return _Bridge.safetyLimit;
      if (bytesEqual(link.entryHash, to)) return _Bridge.reached;
      if (visited.add(hexOf(link.entryHash))) queue.add(link.entryHash);
    }
  }
  return _Bridge.notReached;
}
