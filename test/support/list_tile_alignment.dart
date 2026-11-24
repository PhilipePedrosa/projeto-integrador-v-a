import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

void expectListTileTitlesCentered(WidgetTester tester) {
  final tiles = tester
      .widgetList<CupertinoListTile>(find.byType(CupertinoListTile))
      .where((tile) => tile.subtitle == null)
      .toList();

  expect(tiles, isNotEmpty);
  for (final tile in tiles) {
    final row = find.byWidget(tile);
    final title = find.descendant(of: row, matching: find.byWidget(tile.title));

    expect(
      tester.getCenter(title).dy,
      moreOrLessEquals(tester.getCenter(row).dy, epsilon: 1),
      reason: 'the title of each row sits in the middle of the row',
    );
  }
}
