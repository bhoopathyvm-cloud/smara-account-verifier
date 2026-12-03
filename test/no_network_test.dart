import 'dart:io';

import 'package:smara_account_verifier/smara_account_verifier.dart';
import 'package:test/test.dart';

import 'support/vectors.dart';

/// The tool never opens a network connection and sends no telemetry
/// (task 3.4). Three independent proofs:
///
/// 1. No source file of the tool names a networking API.
/// 2. The runtime dependencies are exactly the two reviewed crypto
///    packages, which do no I/O.
/// 3. Every vector is checked, through the command line, while any socket,
///    HTTP client or server bind throws.
void main() {
  test('no tool source names a networking or process API', () {
    final forbidden = RegExp(
      r'\b(Socket|RawSocket|SecureSocket|ServerSocket|RawDatagramSocket|'
      r'HttpClient|HttpServer|HttpOverrides|WebSocket|InternetAddress|'
      r'NetworkInterface|Process|Isolate\.spawnUri)\b|'
      r'package:http/|dart:html|dart:js|package:web/|dart:ffi',
    );
    final files = [
      ...Directory('lib').listSync(recursive: true),
      ...Directory('bin').listSync(recursive: true),
    ].whereType<File>().where((f) => f.path.endsWith('.dart'));
    expect(files, isNotEmpty);
    for (final file in files) {
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final code = lines[i].split('//').first;
        expect(
          forbidden.hasMatch(code),
          isFalse,
          reason: '${file.path}:${i + 1}: ${lines[i].trim()}',
        );
      }
    }
  });

  test('the runtime dependencies are exactly the reviewed ones', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final deps = RegExp(r'^dependencies:\n((?:  .*\n)+)', multiLine: true)
        .firstMatch(pubspec)!
        .group(1)!
        .split('\n')
        .where((l) => l.trim().isNotEmpty)
        .map((l) => l.trim().split(':').first)
        .toSet();
    expect(deps, {'crypto', 'cryptography'});
  });

  test('every vector is checked with all networking switched off', () async {
    final attempts = <String>[];
    Never refuse(String what) {
      attempts.add(what);
      throw StateError('network access attempted: $what');
    }

    await HttpOverrides.runZoned(
      () => IOOverrides.runZoned(
        () async {
          for (final path in [
            for (final n in chainVectors) chainPath(n),
            for (final n in accountantVectors) accountantPath(n),
          ]) {
            final code = await runCli(
              [path, '--json'],
              out: (_) {},
              err: (_) {},
            );
            expect(code, anyOf(exitPassed, exitFailed), reason: path);
          }
        },
        socketConnect: (host, port, {sourceAddress, sourcePort = 0, timeout}) =>
            refuse('socket $host:$port'),
        socketStartConnect: (host, port, {sourceAddress, sourcePort = 0}) =>
            refuse('socket $host:$port'),
        serverSocketBind: (address, port,
                {backlog = 0, v6Only = false, shared = false}) =>
            refuse('bind $address:$port'),
      ),
      createHttpClient: (_) => refuse('http client'),
    );
    expect(attempts, isEmpty);
  });
}
