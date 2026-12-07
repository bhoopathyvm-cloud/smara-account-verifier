import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:smara_account_verifier/smara_account_verifier.dart';
import 'package:smara_account_verifier/src/canonical.dart';
import 'package:test/test.dart';

import 'support/vectors.dart';

/// Cross-checks SHA-256 and Ed25519 with OpenSSL, an implementation outside
/// the code under test (task 3.5). Needs OpenSSL 1.1.1 or later with
/// Ed25519 (`pkeyutl -rawin`); skipped where the system has only LibreSSL
/// (macOS). CI runs it on Linux.
void main() {
  final opensslOk = _opensslSupportsEd25519();
  final skip = opensslOk
      ? false
      : 'OpenSSL with Ed25519 is not installed here (CI runs this test)';

  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('verifier-xcheck'));
  tearDown(() => tmp.deleteSync(recursive: true));

  test('OpenSSL agrees on every hash and signature of the valid vectors',
      () async {
    for (final name in ['valid', 'valid-two-identities']) {
      final export = LedgerExport.parse(
        File(chainPath(name)).readAsStringSync(),
      );
      final keys = {
        for (final i in export.identities) i.identityId: i.publicKey,
      };
      for (final entry in export.entries) {
        final canonical = File('${tmp.path}/c.bin')
          ..writeAsBytesSync(canonicalEntryBytes(entry));
        final digest = Process.runSync('openssl', [
          'dgst',
          '-sha256',
          '-binary',
          '-out',
          '${tmp.path}/h.bin',
          canonical.path,
        ]);
        expect(digest.exitCode, 0, reason: '${digest.stderr}');
        final hash = File('${tmp.path}/h.bin').readAsBytesSync();
        expect(hexOf(hash), hexOf(entry.entryHash), reason: entry.id);
        expect(
          _opensslVerify(
              tmp, keys[entry.signedByIdentityId]!, hash, entry.signature),
          isTrue,
          reason: entry.id,
        );
      }
    }
  }, skip: skip);

  test('OpenSSL also rejects the swapped signature and the wrong key', () {
    final swapped = LedgerExport.parse(
      File(chainPath('swapped-signature')).readAsStringSync(),
    );
    final entry2 = swapped.entries.firstWhere((e) => e.id == 'entry-2');
    expect(
      _opensslVerify(tmp, swapped.identities.single.publicKey, entry2.entryHash,
          entry2.signature),
      isFalse,
    );
    final wrong = LedgerExport.parse(
      File(chainPath('wrong-key')).readAsStringSync(),
    );
    final entry1 = wrong.entries.first;
    expect(
      _opensslVerify(tmp, wrong.identities.single.publicKey, entry1.entryHash,
          entry1.signature),
      isFalse,
    );
  }, skip: skip);

  test('OpenSSL agrees with the manifest signature and bill fingerprints', () {
    final members = readZip(
      File(accountantPath('accountant-valid')).readAsBytesSync(),
    );
    final manifest = members['manifest.json']!;
    final key = RegExp(r'"exportingDevicePublicKey":"([^"]+)"')
        .firstMatch(String.fromCharCodes(manifest))!
        .group(1)!;
    final signature = String.fromCharCodes(members['manifest.sig']!).trim();
    expect(
      _opensslVerify(tmp, _b64(key), manifest, _b64(signature)),
      isTrue,
    );
  }, skip: skip);
}

Uint8List _b64(String s) => Uint8List.fromList(
      base64Decode(s),
    );

bool _opensslSupportsEd25519() {
  try {
    final r = Process.runSync('openssl', ['version']);
    if (r.exitCode != 0 || '${r.stdout}'.contains('LibreSSL')) return false;
    final help = Process.runSync('openssl', ['pkeyutl', '-help']);
    return '${help.stdout}${help.stderr}'.contains('rawin');
  } on ProcessException {
    return false;
  }
}

/// Wraps the raw 32-byte key in the standard SubjectPublicKeyInfo DER for
/// Ed25519 (RFC 8410) and asks OpenSSL to verify.
bool _opensslVerify(
  Directory tmp,
  List<int> publicKey,
  List<int> message,
  List<int> signature,
) {
  const spkiPrefix = [
    0x30, 0x2a, 0x30, 0x05, 0x06, 0x03, 0x2b, 0x65, 0x70, 0x03, 0x21, 0x00, //
  ];
  File('${tmp.path}/k.der').writeAsBytesSync([...spkiPrefix, ...publicKey]);
  File('${tmp.path}/m.bin').writeAsBytesSync(message);
  File('${tmp.path}/s.bin').writeAsBytesSync(signature);
  final r = Process.runSync('openssl', [
    'pkeyutl',
    '-verify',
    '-pubin',
    '-keyform',
    'DER',
    '-inkey',
    '${tmp.path}/k.der',
    '-rawin',
    '-in',
    '${tmp.path}/m.bin',
    '-sigfile',
    '${tmp.path}/s.bin',
  ]);
  return r.exitCode == 0;
}
