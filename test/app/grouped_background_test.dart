import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final _scaffold = RegExp(r'(CupertinoPageScaffold|LargeTitleScaffold)\(');

void main() {
  test('every page made of inset grouped lists paints the whole page with '
      'the grouped background, so the lists blend with it (RNF02)', () {
    final pages = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))
        .where((file) {
          final source = file.readAsStringSync();
          return source.contains('insetGrouped') && _scaffold.hasMatch(source);
        })
        .toList();

    expect(pages, isNotEmpty);
    for (final page in pages) {
      final source = page.readAsStringSync();
      final scaffolds = _scaffold.allMatches(source).length;
      final groupedBackgrounds = RegExp(
        r'(CupertinoPageScaffold\(|LargeTitleScaffold\(\s*title: [^,]+,)'
        r'\s*backgroundColor: CupertinoColors\.systemGroupedBackground,',
      ).allMatches(source).length;

      expect(groupedBackgrounds, scaffolds, reason: page.path);
    }
  });
}
