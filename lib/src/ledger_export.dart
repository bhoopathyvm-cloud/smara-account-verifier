import 'dart:convert';
import 'dart:typed_data';

import 'bytes.dart';

/// Thrown when a file cannot be read as an input this tool understands.
/// The command line turns it into exit code 2.
class UnreadableInput implements Exception {
  const UnreadableInput(this.message);

  final String message;

  @override
  String toString() => message;
}

/// A ledger chain export, format version 1
/// (docs/spec/verifiable-export-format.md).
class LedgerExport {
  const LedgerExport({
    required this.exportedAt,
    required this.partialCopy,
    required this.identities,
    required this.accounts,
    required this.entries,
    required this.conflictLinks,
  });

  static const formatName = 'smara-ledger-chain';
  static const formatVersion = 1;

  final String exportedAt;
  final bool partialCopy;
  final List<SigningIdentity> identities;
  final List<AccountName> accounts;
  final List<LedgerEntry> entries;
  final List<ConflictLink> conflictLinks;

  /// Parses [text]; throws [UnreadableInput] for anything that is not a
  /// well-formed version-1 export.
  static LedgerExport parse(String text) {
    final Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException catch (e) {
      throw UnreadableInput('The file is not valid JSON (${e.message}).');
    }
    final root = _map(decoded, 'the file');
    if (root['format'] != formatName) {
      throw const UnreadableInput(
        'The file is not a Smara Account ledger chain export '
        '("format" is not "smara-ledger-chain").',
      );
    }
    if (root['formatVersion'] != formatVersion) {
      throw UnreadableInput(
        'The export uses format version ${root['formatVersion']}; this '
        'tool reads version $formatVersion. Get a newer version of the tool.',
      );
    }
    return LedgerExport(
      exportedAt: _string(root, 'exportedAt'),
      partialCopy: root['partialCopy'] == true,
      identities: [
        for (final i in _list(root, 'identities'))
          SigningIdentity._fromJson(_map(i, 'an identity')),
      ],
      accounts: [
        for (final a in _optionalList(root, 'accounts'))
          AccountName._fromJson(_map(a, 'an account')),
      ],
      entries: [
        for (final e in _list(root, 'entries'))
          LedgerEntry._fromJson(_map(e, 'an entry')),
      ],
      conflictLinks: [
        for (final l in _optionalList(root, 'conflictLinks'))
          ConflictLink._fromJson(_map(l, 'a conflict link')),
      ],
    );
  }
}

/// A signing identity: one device's Ed25519 public key.
class SigningIdentity {
  const SigningIdentity({
    required this.identityId,
    required this.publicKey,
    this.continuesIdentityId,
    this.supersedesIdentityId,
  });

  final String identityId;
  final Uint8List publicKey;
  final String? continuesIdentityId;
  final String? supersedesIdentityId;

  static SigningIdentity _fromJson(Map<String, Object?> json) =>
      SigningIdentity(
        identityId: _string(json, 'identityId'),
        publicKey: _base64(json, 'publicKey'),
        continuesIdentityId: _optionalString(json, 'continuesIdentityId'),
        supersedesIdentityId: _optionalString(json, 'supersedesIdentityId'),
      );
}

/// An account's readable name (not signed; for the report only).
class AccountName {
  const AccountName({required this.id, required this.name});

  final String id;
  final String name;

  static AccountName _fromJson(Map<String, Object?> json) =>
      AccountName(id: _string(json, 'id'), name: _string(json, 'name'));
}

/// One posting line of an entry.
class Posting {
  const Posting({
    required this.lineNumber,
    required this.accountId,
    required this.amountMinor,
  });

  final int lineNumber;
  final String accountId;
  final int amountMinor;

  static Posting _fromJson(Map<String, Object?> json) => Posting(
        lineNumber: _int(json, 'lineNumber'),
        accountId: _string(json, 'accountId'),
        amountMinor: _int(json, 'amountMinor'),
      );
}

/// One journal entry with its hash, link and signature.
class LedgerEntry {
  const LedgerEntry({
    required this.id,
    required this.signedByIdentityId,
    required this.deviceChainSequence,
    required this.transactionDate,
    required this.recordedAt,
    required this.description,
    required this.reversesEntryId,
    required this.migratedFromEntryId,
    required this.postings,
    required this.previousEntryHash,
    required this.entryHash,
    required this.signature,
  });

  final String id;
  final String signedByIdentityId;
  final int deviceChainSequence;
  final String transactionDate;
  final String recordedAt;
  final String? description;
  final String? reversesEntryId;
  final String? migratedFromEntryId;
  final List<Posting> postings;
  final Uint8List previousEntryHash;
  final Uint8List entryHash;
  final Uint8List signature;

  static LedgerEntry _fromJson(Map<String, Object?> json) => LedgerEntry(
        id: _string(json, 'id'),
        signedByIdentityId: _string(json, 'signedByIdentityId'),
        deviceChainSequence: _int(json, 'deviceChainSequence'),
        transactionDate: _string(json, 'transactionDate'),
        recordedAt: _string(json, 'recordedAt'),
        description: _optionalString(json, 'description'),
        reversesEntryId: _optionalString(json, 'reversesEntryId'),
        migratedFromEntryId: _optionalString(json, 'migratedFromEntryId'),
        postings: [
          for (final p in _list(json, 'postings'))
            Posting._fromJson(_map(p, 'a posting')),
        ],
        previousEntryHash: _hex(json, 'previousEntryHash'),
        entryHash: _hex(json, 'entryHash'),
        signature: _base64(json, 'signature'),
      );
}

/// A remembered reversal another linked device signed (see the spec,
/// "Conflict links").
class ConflictLink {
  const ConflictLink({
    required this.identityId,
    required this.sequence,
    required this.entryHash,
    required this.previousHash,
  });

  final String identityId;
  final int sequence;
  final Uint8List entryHash;
  final Uint8List previousHash;

  static ConflictLink _fromJson(Map<String, Object?> json) => ConflictLink(
        identityId: _string(json, 'identityId'),
        sequence: _int(json, 'sequence'),
        entryHash: _hex(json, 'entryHash'),
        previousHash: _hex(json, 'previousHash'),
      );
}

Map<String, Object?> _map(Object? value, String what) {
  if (value is Map<String, Object?>) return value;
  throw UnreadableInput('Expected an object for $what.');
}

List<Object?> _list(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is List<Object?>) return value;
  throw UnreadableInput('Missing or invalid list "$key".');
}

List<Object?> _optionalList(Map<String, Object?> json, String key) =>
    json[key] == null ? const [] : _list(json, key);

String _string(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is String) return value;
  throw UnreadableInput('Missing or invalid text "$key".');
}

String? _optionalString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is String) return value;
  throw UnreadableInput('Invalid text "$key".');
}

int _int(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is int) return value;
  throw UnreadableInput('Missing or invalid whole number "$key".');
}

Uint8List _hex(Map<String, Object?> json, String key) {
  final bytes = tryParseHex(_string(json, key));
  if (bytes == null) throw UnreadableInput('Invalid hex in "$key".');
  return bytes;
}

Uint8List _base64(Map<String, Object?> json, String key) {
  try {
    return base64Decode(_string(json, key));
  } on FormatException {
    throw UnreadableInput('Invalid Base64 in "$key".');
  }
}
