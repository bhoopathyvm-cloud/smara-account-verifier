import 'dart:convert';

import 'chain_check.dart';
import 'ledger_export.dart';
import 'manifest_check.dart';
import 'verify.dart';
import 'version.dart';

/// Exit code: every check passed.
const exitPassed = 0;

/// Exit code: at least one check failed.
const exitFailed = 1;

/// Exit code: the file could not be read (or the command was wrong).
const exitUnreadable = 2;

/// The console report, in plain words.
String renderText(VerificationReport report) {
  final out = StringBuffer()
    ..writeln('Smara Account verifier $verifierVersion')
    ..writeln('File: ${report.fileName}')
    ..writeln();
  final ledger = report.ledger;
  final chain = report.chain;
  if (ledger != null && chain != null) _renderChain(out, ledger, chain);
  final manifest = report.manifest;
  if (manifest != null) _renderManifest(out, manifest);
  out
    ..writeln(
      report.passed
          ? 'RESULT: PASSED - every check passed (exit code 0).'
          : 'RESULT: FAILED - at least one check failed (exit code 1).',
    )
    ..writeln('This check ran offline. Nothing was sent anywhere.');
  return out.toString();
}

void _renderChain(StringBuffer out, LedgerExport ledger, ChainCheckResult r) {
  final counts = <EntryVerdict, int>{};
  for (final v in r.verdictByEntryId.values) {
    counts[v] = (counts[v] ?? 0) + 1;
  }
  out
    ..writeln('Ledger chain (exported ${ledger.exportedAt})')
    ..writeln(
      '  ${r.passed ? 'PASSED' : 'FAILED'}: '
      '${r.verdictByEntryId.length} entries, '
      '${counts[EntryVerdict.verified] ?? 0} verified.',
    );
  if (ledger.partialCopy) {
    out.writeln(
      '  Note: this is a partial copy; missing entries outside its scope '
      'are not counted as breaks.',
    );
  }
  final firstBreak = r.firstBreakEntryId;
  if (firstBreak != null) {
    final entry = ledger.entries.firstWhere((e) => e.id == firstBreak);
    final excluded = counts[EntryVerdict.excludedAfterBreak] ?? 0;
    out
      ..writeln(
        '  First break: entry $firstBreak '
        '(${entry.transactionDate}, "${entry.description ?? ''}")',
      )
      ..writeln('    Reason: ${explainVerdict(r.firstBreakReason!)}.')
      ..writeln(
        '    What follows: entries before it on the same chain are '
        'unaffected; $excluded later '
        '${excluded == 1 ? 'entry' : 'entries'} on that chain cannot be '
        'trusted.',
      );
    final others = r.verdictByEntryId.entries.where(
      (e) =>
          e.key != firstBreak &&
          e.value != EntryVerdict.verified &&
          e.value != EntryVerdict.excludedAfterBreak,
    );
    for (final other in others) {
      out.writeln(
        '  Also failed: entry ${other.key}: ${explainVerdict(other.value)}.',
      );
    }
  }
  out.writeln('  Signing keys (compare the fingerprint with the book owner):');
  for (final identity in ledger.identities) {
    final signed = ledger.entries
        .where((e) => e.signedByIdentityId == identity.identityId)
        .length;
    out
      ..writeln(
        '    ${identity.identityId}: $signed '
        '${signed == 1 ? 'entry' : 'entries'}',
      )
      ..writeln('      fingerprint ${keyFingerprint(identity.publicKey)}');
  }
  out.writeln();
}

void _renderManifest(StringBuffer out, ManifestCheckResult m) {
  final matching = m.bills.values.where((v) => v == BillVerdict.matches);
  out
    ..writeln('Accountant export, period ${m.periodId}')
    ..writeln(
      '  ${m.passed ? 'PASSED' : 'FAILED'}: '
      '${m.bills.length} bills listed, ${matching.length} match.',
    )
    ..writeln(
      m.signatureValid
          ? '  Signature of manifest.json: valid.'
          : '  Signature of manifest.json: NOT valid - the list of bills was '
              'changed after it was signed, or signed by another key.',
    );
  for (final MapEntry(:key, :value) in m.bills.entries) {
    if (value == BillVerdict.changed) {
      out.writeln('  Changed after signing: $key');
    } else if (value == BillVerdict.missing) {
      out.writeln('  Listed but missing from the ZIP: $key');
    }
  }
  for (final name in m.unlistedFiles) {
    out.writeln('  Not covered by the signature (for information): $name');
  }
  out
    ..writeln('  Signing key fingerprint ${keyFingerprint(m.publicKey)}')
    ..writeln();
}

/// The machine-readable result (`--json`).
String renderJson(VerificationReport report) {
  final ledger = report.ledger;
  final chain = report.chain;
  final manifest = report.manifest;
  return const JsonEncoder.withIndent('  ').convert({
    'tool': 'smara-account-verifier',
    'version': verifierVersion,
    'file': report.fileName,
    'passed': report.passed,
    'exitCode': report.passed ? exitPassed : exitFailed,
    'chain': chain == null || ledger == null
        ? null
        : {
            ...chain.toJson(),
            'exportedAt': ledger.exportedAt,
            'partialCopy': ledger.partialCopy,
            'signers': [
              for (final identity in ledger.identities)
                {
                  'identityId': identity.identityId,
                  'publicKey': base64Encode(identity.publicKey),
                  'fingerprint': keyFingerprint(identity.publicKey),
                },
            ],
          },
    'manifest': manifest == null
        ? null
        : {
            ...manifest.toJson(),
            'periodId': manifest.periodId,
            'publicKey': base64Encode(manifest.publicKey),
            'fingerprint': keyFingerprint(manifest.publicKey),
            'unlistedFiles': manifest.unlistedFiles,
          },
  });
}

/// The `--json` result for a file that could not be read.
String renderUnreadableJson(String fileName, String message) =>
    const JsonEncoder.withIndent('  ').convert({
      'tool': 'smara-account-verifier',
      'version': verifierVersion,
      'file': fileName,
      'passed': false,
      'exitCode': exitUnreadable,
      'error': message,
    });
