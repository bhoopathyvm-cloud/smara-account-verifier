import 'dart:io' show File, FileSystemException;
import 'dart:typed_data';

import 'ledger_export.dart';
import 'report.dart';
import 'verify.dart';
import 'version.dart';

const usage = '''
Usage: smara-verify <file> [--json]

Checks, offline, that books exported from Smara Account were not changed
after the fact.

  <file>     A ledger chain export (*.smara-chain.json), an accountant export
             ZIP (with manifest.json and manifest.sig), or a ZIP holding both.
  --json     Print a machine-readable result instead of the report.
  --help     Show this help.
  --version  Show the version.

Exit codes: 0 every check passed, 1 a check failed, 2 the file could not be
read (or the command was wrong).
''';

/// Runs the command line with [args]; writes to [out] and [err] and returns
/// the exit code. Reads only the one file named in [args].
Future<int> runCli(
  List<String> args, {
  required void Function(String) out,
  required void Function(String) err,
}) async {
  var json = false;
  final paths = <String>[];
  for (final arg in args) {
    switch (arg) {
      case '--json':
        json = true;
      case '--help' || '-h':
        out(usage);
        return exitPassed;
      case '--version':
        out('smara-verify $verifierVersion');
        return exitPassed;
      default:
        if (arg.startsWith('-') && arg != '-') {
          err('Unknown option: $arg\n\n$usage');
          return exitUnreadable;
        }
        paths.add(arg);
    }
  }
  if (paths.length != 1) {
    err(usage);
    return exitUnreadable;
  }
  final path = paths.single;
  Uint8List bytes;
  try {
    bytes = File(path).readAsBytesSync();
  } on FileSystemException catch (e) {
    return _unreadable(
      path,
      'Cannot open the file: ${e.message}.',
      json,
      out,
      err,
    );
  }
  try {
    final report = await verifyBytes(bytes, fileName: path);
    out(json ? renderJson(report) : renderText(report));
    return report.passed ? exitPassed : exitFailed;
  } on UnreadableInput catch (e) {
    return _unreadable(path, e.message, json, out, err);
  }
}

int _unreadable(
  String path,
  String message,
  bool json,
  void Function(String) out,
  void Function(String) err,
) {
  if (json) {
    out(renderUnreadableJson(path, message));
  } else {
    err(
      'Smara Account verifier $verifierVersion\n'
      'File: $path\n\n'
      'COULD NOT READ THE FILE (exit code 2): $message\n'
      'Nothing was checked. Ask the book owner for a new export.',
    );
  }
  return exitUnreadable;
}
