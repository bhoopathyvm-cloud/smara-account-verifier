import 'dart:convert';
import 'dart:typed_data';

import 'bytes.dart';
import 'crypto_primitives.dart';
import 'ledger_export.dart';

/// The verdict on one bill listed in `manifest.json`.
enum BillVerdict {
  /// The file's SHA-256 matches the signed fingerprint.
  matches,

  /// The file is there but its content differs from what was signed.
  changed,

  /// The manifest lists the file but the ZIP does not hold it.
  missing,
}

/// The result of [checkManifest].
class ManifestCheckResult {
  const ManifestCheckResult({
    required this.signatureValid,
    required this.publicKey,
    required this.periodId,
    required this.bills,
    required this.unlistedFiles,
  });

  /// Whether `manifest.sig` is a valid Ed25519 signature over the exact
  /// bytes of `manifest.json`, by the key inside it.
  final bool signatureValid;
  final Uint8List publicKey;
  final String periodId;
  final Map<String, BillVerdict> bills;

  /// Files in the ZIP that the manifest does not list (other than
  /// `manifest.json`, `manifest.sig` and `summary.csv`). Reported, not a
  /// failure: the manifest signs bills only.
  final List<String> unlistedFiles;

  bool get passed =>
      signatureValid && bills.values.every((v) => v == BillVerdict.matches);

  /// The shape the golden vectors' `expected.json` uses.
  Map<String, Object?> toJson() => {
        'passed': passed,
        'manifestSignatureValid': signatureValid,
        'bills': {
          for (final MapEntry(:key, :value) in bills.entries) key: value.name,
        },
      };
}

/// Checks an accountant export: first `manifest.sig` over the exact bytes
/// of `manifest.json` with the public key inside it, then each listed
/// bill's SHA-256 against the file in [members]. Throws [UnreadableInput]
/// when the manifest itself cannot be read.
Future<ManifestCheckResult> checkManifest(
  Map<String, Uint8List> members, {
  CryptoPrimitives crypto = const CryptoPrimitives(),
}) async {
  final manifestBytes = members['manifest.json'];
  final signatureFile = members['manifest.sig'];
  if (manifestBytes == null || signatureFile == null) {
    throw const UnreadableInput(
      'The ZIP has no manifest.json and manifest.sig to check.',
    );
  }
  final Map<String, Object?> manifest;
  final Uint8List publicKey;
  final Uint8List signature;
  final List<Map<String, Object?>> items;
  try {
    manifest = jsonDecode(utf8.decode(manifestBytes)) as Map<String, Object?>;
    publicKey = base64Decode(manifest['exportingDevicePublicKey'] as String);
    signature = base64Decode(utf8.decode(signatureFile).trim());
    items = (manifest['items'] as List<Object?>)
        .cast<Map<String, Object?>>()
        .toList();
  } on Object {
    throw const UnreadableInput(
      'manifest.json or manifest.sig is not in the expected format.',
    );
  }

  final signatureValid = await crypto.ed25519Verify(
    publicKey: publicKey,
    message: manifestBytes,
    signature: signature,
  );
  final bills = <String, BillVerdict>{};
  for (final item in items) {
    final fileName = item['fileName'];
    final expected = item['sha256'];
    if (fileName is! String || expected is! String) {
      throw const UnreadableInput('A manifest item has no fileName or sha256.');
    }
    final bytes = members[fileName];
    bills[fileName] = bytes == null
        ? BillVerdict.missing
        : hexOf(crypto.sha256(bytes)) == expected.toLowerCase()
            ? BillVerdict.matches
            : BillVerdict.changed;
  }
  const own = {'manifest.json', 'manifest.sig', 'summary.csv'};
  return ManifestCheckResult(
    signatureValid: signatureValid,
    publicKey: publicKey,
    periodId:
        manifest['periodId'] is String ? manifest['periodId'] as String : '',
    bills: bills,
    unlistedFiles: [
      for (final name in members.keys)
        if (!own.contains(name) &&
            !bills.containsKey(name) &&
            !name.endsWith('.smara-chain.json'))
          name,
    ]..sort(),
  );
}
