import 'dart:io';

import 'package:test/test.dart';

/// Every test file is a guard and has its own description in
/// docs/agents/test-guards/ (AGENTS.md, "Guards").
void main() {
  test('every test file is described in docs/agents/test-guards/', () {
    final docs = Directory('docs/agents/test-guards')
        .listSync()
        .whereType<File>()
        .map((f) => f.readAsStringSync())
        .join('\n');
    final tests = Directory('test')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('_test.dart'))
        .map((f) => f.uri.pathSegments.last)
        .where((name) => name != 'guard_docs_test.dart');
    for (final name in tests) {
      expect(docs, contains('test/$name'), reason: name);
    }
  });
}
