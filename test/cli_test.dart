import 'dart:convert';
import 'dart:io';

import 'package:smara_account_verifier/smara_account_verifier.dart';
import 'package:test/test.dart';

import 'support/vectors.dart';

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('verifier-cli'));
  tearDown(() => tmp.deleteSync(recursive: true));

  Future<(int, String, String)> run(List<String> args) async {
    final out = StringBuffer();
    final err = StringBuffer();
    final code = await runCli(args, out: out.writeln, err: err.writeln);
    return (code, '$out', '$err');
  }

  String write(String name, List<int> bytes) {
    final file = File('${tmp.path}/$name')..writeAsBytesSync(bytes);
    return file.path;
  }

  test('a valid export passes with exit code 0 and says so in words', () async {
    final (code, out, _) = await run([chainPath('valid')]);
    expect(code, exitPassed);
    expect(out, contains('RESULT: PASSED'));
    expect(out, contains('4 entries, 4 verified'));
    expect(out, contains('fingerprint '));
    expect(out, contains('Nothing was sent anywhere'));
  });

  test('a tampered export fails with exit code 1 and names the entry',
      () async {
    final (code, out, _) = await run([chainPath('removed-entry')]);
    expect(code, exitFailed);
    expect(out, contains('RESULT: FAILED'));
    expect(out, contains('First break: entry entry-3'));
    expect(out, contains('1 later entry on that chain cannot be trusted'));
  });

  test('--json prints a machine-readable result', () async {
    final (code, out, _) = await run([chainPath('wrong-key'), '--json']);
    expect(code, exitFailed);
    final json = jsonDecode(out) as Map<String, Object?>;
    expect(json['passed'], isFalse);
    expect(json['exitCode'], 1);
    final chain = json['chain']! as Map<String, Object?>;
    expect(chain['firstBreakEntryId'], 'entry-1');
    expect(chain['firstBreakReason'], 'signatureInvalid');
  });

  test('the accountant export reports a changed bill by name', () async {
    final (code, out, _) =
        await run([accountantPath('accountant-bill-changed')]);
    expect(code, exitFailed);
    expect(out, contains('Signature of manifest.json: valid.'));
    expect(out, contains('Changed after signing: bills/Groceries/'));
  });

  group('exit code 2 when the file cannot be read', () {
    test('missing file', () async {
      final (code, _, err) = await run(['${tmp.path}/nope.json']);
      expect(code, exitUnreadable);
      expect(err, contains('COULD NOT READ THE FILE'));
    });
    test('not JSON', () async {
      final (code, _, _) = await run([write('a.json', utf8.encode('hello'))]);
      expect(code, exitUnreadable);
    });
    test('binary garbage', () async {
      final (code, _, _) = await run([
        write('b.bin', [0xff, 0xfe, 0x00])
      ]);
      expect(code, exitUnreadable);
    });
    test('another JSON document', () async {
      final (code, _, _) = await run([write('c.json', utf8.encode('{}'))]);
      expect(code, exitUnreadable);
    });
    test('a newer format version', () async {
      final text = File(chainPath('valid'))
          .readAsStringSync()
          .replaceFirst('"formatVersion": 1', '"formatVersion": 2');
      final (code, _, err) = await run([write('d.json', utf8.encode(text))]);
      expect(code, exitUnreadable);
      expect(err, contains('format version 2'));
    });
    test('an entry with bad hex', () async {
      final text = File(chainPath('valid'))
          .readAsStringSync()
          .replaceFirst('"entryHash": "', '"entryHash": "zz');
      final (code, _, _) = await run([write('e.json', utf8.encode(text))]);
      expect(code, exitUnreadable);
    });
    test('a truncated ZIP', () async {
      final zip = File(accountantPath('accountant-valid')).readAsBytesSync();
      final (code, _, _) = await run([write('f.zip', zip.sublist(0, 100))]);
      expect(code, exitUnreadable);
    });
    test('--json still prints a result', () async {
      final (code, out, _) = await run(['${tmp.path}/nope.json', '--json']);
      expect(code, exitUnreadable);
      expect((jsonDecode(out) as Map)['exitCode'], 2);
    });
    test('no file, two files, or an unknown option', () async {
      expect((await run([])).$1, exitUnreadable);
      expect((await run(['a', 'b'])).$1, exitUnreadable);
      expect((await run(['--upload', 'a'])).$1, exitUnreadable);
    });
  });

  test('--help and --version exit 0', () async {
    expect((await run(['--help'])).$1, exitPassed);
    final (code, out, _) = await run(['--version']);
    expect(code, exitPassed);
    expect(out.trim(), 'smara-verify $verifierVersion');
  });

  test('the version matches pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(
      RegExp(r'^version: (\S+)$', multiLine: true)
          .firstMatch(pubspec)!
          .group(1),
      verifierVersion,
    );
  });

  test('the worked example in example/ gives the documented results', () async {
    expect(
        (await run(['example/sample-books.smara-chain.json'])).$1, exitPassed);
    expect((await run(['example/sample-books-changed.smara-chain.json'])).$1,
        exitFailed);
    expect(
        (await run(['example/sample-accountant-export.zip'])).$1, exitPassed);
  });
}
