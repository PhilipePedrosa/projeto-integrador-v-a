import 'package:conecta/core/presentation/components/brand_logo.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _withTheme(CupertinoThemeData theme) {
  return CupertinoApp(
    theme: theme,
    home: const Center(child: BrandLogo(width: 200)),
  );
}

void main() {
  testWidgets('in the light theme, the logo is shown without a plate', (
    tester,
  ) async {
    await tester.pumpWidget(_withTheme(ConectaTheme.light()));

    expect(find.byType(Image), findsOneWidget);
    expect(find.byKey(BrandLogo.plateKey), findsNothing);
  });

  testWidgets('in the dark theme, the logo is shown on a rounded white plate', (
    tester,
  ) async {
    await tester.pumpWidget(_withTheme(ConectaTheme.dark()));

    final plate = tester.widget<DecoratedBox>(find.byKey(BrandLogo.plateKey));
    final decoration = plate.decoration as BoxDecoration;

    expect(decoration.color, CupertinoColors.white);
    expect(decoration.borderRadius, isNotNull);
    expect(
      find.descendant(
        of: find.byKey(BrandLogo.plateKey),
        matching: find.byType(Image),
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'the logo has the "Hot Petro Auto Posto" label for screen readers',
    (tester) async {
      await tester.pumpWidget(_withTheme(ConectaTheme.light()));

      expect(find.bySemanticsLabel('Hot Petro Auto Posto'), findsOneWidget);
    },
  );
}
