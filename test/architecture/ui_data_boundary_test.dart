import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The layering rules from docs/architecture.md, checked on every run.
void main() {
  List<File> dartFiles(String dir) => [
    for (final f in Directory(dir).listSync(recursive: true))
      if (f is File && f.path.endsWith('.dart')) f,
  ];

  List<String> offending(Iterable<File> files, RegExp forbidden) => [
    for (final file in files)
      for (final (i, line) in file.readAsLinesSync().indexed)
        if (forbidden.hasMatch(line)) '${file.path}:${i + 1}: ${line.trim()}',
  ];

  test('views, view models and widgets do not talk to Firebase directly', () {
    // Every Firebase read and write goes through lib/data (repositories) or
    // a service, so data rules live in one place and the UI can be tested
    // with fakes.
    final ui = [
      ...dartFiles('lib/features'),
      ...dartFiles('lib/core/widgets'),
    ].where((f) => !f.path.contains('/services/'));
    final offenders = offending(
      ui,
      RegExp(
        r'FirebaseFirestore\.instance|FirebaseAuth\.instance|\.collection\(',
      ),
    );
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });

  test('views and widgets get their data through view models', () {
    // A screen or widget asks its view model for data and actions; only the
    // view model talks to repositories or opens live queries, so the logic
    // can be tested without building widgets.
    //
    // Small widgets not converted yet. Remove a line when you convert it.
    const notYetConverted = {
      'lib/features/profile/widgets/account_security_card.dart',
      'lib/features/traffic_violations/widgets/pick_rental_sheet.dart',
      'lib/features/traffic_violations/widgets/traffic_violations_admin_panel.dart',
    };
    final ui = dartFiles('lib/features').where(
      (f) =>
          (f.path.contains('/views/') || f.path.contains('/widgets/')) &&
          !notYetConverted.contains(f.path),
    );
    final offenders = offending(
      ui,
      RegExp(
        r'''^import .*data/(?!firestore_)\w+_repository\.dart|Repository\.instance|'''
        r'''\.snapshots\(\)|Service\.watch\w*\(''',
      ),
    );
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });

  test('core and data never import a feature', () {
    // Features build on core and data, never the other way round, so a
    // feature can change or be removed without touching shared code.
    final offenders = offending([
      ...dartFiles('lib/core'),
      ...dartFiles('lib/data'),
    ], RegExp(r'''^import .*features/'''));
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });
}
