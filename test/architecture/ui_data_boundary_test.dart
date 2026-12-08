import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Screens and widgets show data; they don't fetch or store it. Every
/// Firebase read and write goes through lib/data (repositories) or
/// lib/services, so a feature's data rules live in one place and the UI can
/// be tested with fakes. See docs/architecture.md.
void main() {
  test('screens and widgets do not talk to Firebase directly', () {
    final forbidden = RegExp(
      r'FirebaseFirestore\.instance|FirebaseAuth\.instance|\.collection\(',
    );
    final offenders = <String>[];
    for (final dir in ['lib/screens', 'lib/widgets']) {
      for (final file in Directory(dir).listSync(recursive: true)) {
        if (file is! File || !file.path.endsWith('.dart')) continue;
        final lines = file.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          if (forbidden.hasMatch(lines[i])) {
            offenders.add('${file.path}:${i + 1}: ${lines[i].trim()}');
          }
        }
      }
    }
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });
}
