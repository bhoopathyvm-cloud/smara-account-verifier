import 'dart:convert';
import 'dart:typed_data';

import 'bytes.dart';
import 'chain_check.dart';
import 'crypto_primitives.dart';
import 'ledger_export.dart';
import 'manifest_check.dart';
import 'zip_reader.dart';

/// Everything one run found in one input file.
class VerificationReport {
  const VerificationReport({
    required this.fileName,
    this.ledger,
    this.chain,
    this.manifest,
  });

  final String fileName;
  final LedgerExport? ledger;
  final ChainCheckResult? chain;
  final ManifestCheckResult? manifest;

  /// True when every check that ran passed.
  bool get passed => (chain?.passed ?? true) && (manifest?.passed ?? true);
}

/// The fingerprint a person compares: SHA-256 of the 32-byte public key,
/// hex, in groups of four.
String keyFingerprint(
  List<int> publicKey, {
  CryptoPrimitives crypto = const CryptoPrimitives(),
}) {
  final hex = hexOf(crypto.sha256(publicKey));
  return [for (var i = 0; i < hex.length; i += 4) hex.substring(i, i + 4)]
      .join(' ');
}

/// Checks the input [bytes]: a ledger chain export (`.smara-chain.json`),
/// an accountant export ZIP (`manifest.json` and `manifest.sig` plus
/// bills), or a ZIP that holds both. Throws [UnreadableInput] when the file
/// is none of these. Reads nothing else and writes nothing.
Future<VerificationReport> verifyBytes(
  Uint8List bytes, {
  required String fileName,
  CryptoPrimitives crypto = const CryptoPrimitives(),
}) async {
  if (looksLikeZip(bytes)) {
    final members = readZip(bytes);
    final chainFiles = [
      for (final name in members.keys)
        if (name.endsWith('.smara-chain.json')) name,
    ];
    if (chainFiles.length > 1) {
      throw const UnreadableInput(
        'The ZIP holds more than one ledger chain export; check them one by '
        'one.',
      );
    }
    final hasManifest = members.containsKey('manifest.json') ||
        members.containsKey('manifest.sig');
    if (chainFiles.isEmpty && !hasManifest) {
      throw const UnreadableInput(
        'The ZIP holds neither a ledger chain export nor a signed manifest.',
      );
    }
    LedgerExport? ledger;
    ChainCheckResult? chain;
    if (chainFiles.isNotEmpty) {
      ledger = LedgerExport.parse(_utf8(members[chainFiles.single]!));
      chain = await checkLedgerChain(ledger, crypto: crypto);
    }
    return VerificationReport(
      fileName: fileName,
      ledger: ledger,
      chain: chain,
      manifest:
          hasManifest ? await checkManifest(members, crypto: crypto) : null,
    );
  }
  final ledger = LedgerExport.parse(_utf8(bytes));
  return VerificationReport(
    fileName: fileName,
    ledger: ledger,
    chain: await checkLedgerChain(ledger, crypto: crypto),
  );
}

String _utf8(List<int> bytes) {
  try {
    return utf8.decode(bytes);
  } on FormatException {
    throw const UnreadableInput('The file is not UTF-8 text or a ZIP file.');
  }
}
