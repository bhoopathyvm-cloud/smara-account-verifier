import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:smara_account_verifier/smara_account_verifier.dart';
import 'package:test/test.dart';

import 'support/vectors.dart';

void main() {
  test('reads the stored members of the app accountant export', () {
    final members = readZip(
      File(accountantPath('accountant-valid')).readAsBytesSync(),
    );
    expect(members.keys, containsAll(['manifest.json', 'manifest.sig']));
  });

  test('reads deflated members (an export re-zipped by another tool)',
      () async {
    final chain = File(chainPath('valid')).readAsBytesSync();
    final zip = _zip({'books.smara-chain.json': chain}, deflate: true);
    expect(readZip(zip)['books.smara-chain.json'], chain);
    final report = await verifyBytes(zip, fileName: 'x.zip');
    expect(report.passed, isTrue);
    expect(report.chain, isNotNull);
  });

  test('refuses an encrypted member and an unknown method', () {
    expect(
      () => readZip(_zip({'a': utf8.encode('x')}, flags: 1)),
      throwsA(isA<UnreadableInput>()),
    );
    expect(
      () => readZip(_zip({'a': utf8.encode('x')}, method: 12)),
      throwsA(isA<UnreadableInput>()),
    );
  });

  test('a ZIP with neither export nor manifest is unreadable', () {
    expect(
      () => verifyBytes(_zip({'a.txt': utf8.encode('x')}), fileName: 'z'),
      throwsA(isA<UnreadableInput>()),
    );
  });
}

/// Minimal ZIP writer for tests (CRC left 0: the reader does not check it;
/// the SHA-256 fingerprints carry the integrity).
Uint8List _zip(
  Map<String, List<int>> files, {
  bool deflate = false,
  int flags = 0,
  int? method,
}) {
  final out = BytesBuilder();
  final central = BytesBuilder();
  void u16(BytesBuilder b, int v) => b.add([v & 0xff, v >> 8 & 0xff]);
  void u32(BytesBuilder b, int v) =>
      b.add([v & 0xff, v >> 8 & 0xff, v >> 16 & 0xff, v >> 24 & 0xff]);
  final m = method ?? (deflate ? 8 : 0);
  for (final MapEntry(:key, :value) in files.entries) {
    final data = deflate ? ZLibEncoder(raw: true).convert(value) : value;
    final name = utf8.encode(key);
    final offset = out.length;
    u32(out, 0x04034b50);
    u16(out, 20);
    u16(out, flags);
    u16(out, m);
    u32(out, 0);
    u32(out, 0);
    u32(out, data.length);
    u32(out, value.length);
    u16(out, name.length);
    u16(out, 0);
    out
      ..add(name)
      ..add(data);
    u32(central, 0x02014b50);
    u16(central, 20);
    u16(central, 20);
    u16(central, flags);
    u16(central, m);
    u32(central, 0);
    u32(central, 0);
    u32(central, data.length);
    u32(central, value.length);
    u16(central, name.length);
    u16(central, 0);
    u16(central, 0);
    u16(central, 0);
    u16(central, 0);
    u32(central, 0);
    u32(central, offset);
    central.add(name);
  }
  final centralOffset = out.length;
  final centralBytes = central.toBytes();
  out.add(centralBytes);
  u32(out, 0x06054b50);
  u16(out, 0);
  u16(out, 0);
  u16(out, files.length);
  u16(out, files.length);
  u32(out, centralBytes.length);
  u32(out, centralOffset);
  u16(out, 0);
  return out.toBytes();
}
