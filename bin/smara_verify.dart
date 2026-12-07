import 'dart:io';

import 'package:smara_account_verifier/smara_account_verifier.dart';

Future<void> main(List<String> args) async {
  exitCode = await runCli(args, out: stdout.writeln, err: stderr.writeln);
}
