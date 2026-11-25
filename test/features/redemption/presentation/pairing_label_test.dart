import 'package:conecta/core/presentation/theme/brand_colors.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/redemption/domain/pairing_stage.dart';
import 'package:conecta/features/redemption/presentation/pairing_label.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<List<Color?>> pumpLabel(
    WidgetTester tester,
    PairingStage stage, {
    CupertinoThemeData? theme,
  }) async {
    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: Center(
          child: PairingLabel(stage: stage, text: 'Conectado'),
        ),
      ),
    );

    return [
      for (final icon in tester.widgetList<Icon>(find.byType(Icon))) icon.color,
    ];
  }

  final gray = CupertinoColors.systemGrey3.color;
  final green = ConectaTheme.light().primaryColor;

  for (final (stage, colors, name) in [
    (PairingStage.searching, [BrandColors.yellow, gray], 'yellow and gray'),
    (PairingStage.pairing, [BrandColors.yellow, BrandColors.yellow], 'yellow'),
    (PairingStage.paired, [green, green], 'green'),
  ]) {
    testWidgets('while ${stage.name}, draws the two people in $name (telas, '
        'principle 12, HU38)', (tester) async {
      final drawn = await pumpLabel(tester, stage);

      expect(
        drawn.map((color) => color!.toARGB32()),
        colors.map((color) => color.toARGB32()),
      );
      expect(find.text('Conectado'), findsOneWidget);
    });
  }

  testWidgets('the screen reader reads only the text of the label', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpLabel(tester, PairingStage.paired);

    expect(find.bySemanticsLabel('Conectado'), findsOneWidget);
    semantics.dispose();
  });

  for (final (name, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets('in the $name theme, the text meets the contrast guideline', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpLabel(tester, PairingStage.searching, theme: theme);

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });
  }
}
