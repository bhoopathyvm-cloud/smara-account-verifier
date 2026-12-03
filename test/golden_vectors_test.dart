import 'dart:io';

import 'package:smara_account_verifier/smara_account_verifier.dart';
import 'package:test/test.dart';

import 'support/vectors.dart';

/// Verdict parity with the app (task 3.5): an export the app calls intact
/// passes here, one it calls tampered fails here, with the same verdict on
/// every entry and the same first break.
void main() {
  final expected = expectedVerdicts();

  group('ledger chain vectors', () {
    for (final name in chainVectors) {
      test('$name gives the app verdict', () async {
        final report = await verifyBytes(
          File(chainPath(name)).readAsBytesSync(),
          fileName: name,
        );
        expect(report.chain!.toJson(), expected[name]);
        expect(report.manifest, isNull);
      });
    }
  });

  group('accountant export vectors', () {
    final accountant = expected['accountant']! as Map<String, Object?>;
    for (final name in accountantVectors) {
      test('$name gives the app verdict', () async {
        final report = await verifyBytes(
          File(accountantPath(name)).readAsBytesSync(),
          fileName: name,
        );
        expect(report.manifest!.toJson(), accountant[name]);
        expect(report.chain, isNull);
      });
    }
  });

  test('both directions: intact passes with 0, tampered fails with 1',
      () async {
    final paths = {
      for (final n in chainVectors) chainPath(n): expected[n],
      for (final n in accountantVectors)
        accountantPath(n): (expected['accountant']! as Map)[n],
    };
    for (final MapEntry(:key, :value) in paths.entries) {
      final passed = (value! as Map)['passed'] as bool;
      final code = await runCli([key], out: (_) {}, err: (_) {});
      expect(code, passed ? exitPassed : exitFailed, reason: key);
    }
    // At least the five required cases are present.
    expect(
        chainVectors.where((n) => (expected[n]! as Map)['passed'] == false), [
      'changed-entry',
      'removed-entry',
      'swapped-signature',
      'wrong-key',
    ]);
  });

  test('the first break names the entry the app names', () async {
    final report = await verifyBytes(
      File(chainPath('changed-entry')).readAsBytesSync(),
      fileName: 'changed-entry',
    );
    expect(report.chain!.firstBreakEntryId, 'entry-2');
    expect(report.chain!.firstBreakReason, EntryVerdict.hashMismatch);
    expect(renderText(report), contains('First break: entry entry-2'));
  });
}
