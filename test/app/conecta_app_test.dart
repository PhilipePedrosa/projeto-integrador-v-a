import 'package:conecta/app/conecta_app.dart';
import 'package:conecta/app/customer_tab_bar.dart';
import 'package:conecta/app/routes.dart';
import 'package:conecta/core/presentation/theme/brand_colors.dart';
import 'package:conecta/features/access/domain/app_theme.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_dependencies.dart';

void main() {
  void setDeviceBrightness(WidgetTester tester, Brightness brightness) {
    tester.platformDispatcher.platformBrightnessTestValue = brightness;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
  }

  Widget app({AppTheme initialTheme = AppTheme.automatic}) {
    return withDependencies(
      fakeDependencies(),
      ConectaApp(initialRoute: Routes.customerHome, initialTheme: initialTheme),
    );
  }

  CupertinoThemeData currentTheme(WidgetTester tester) {
    return CupertinoTheme.of(tester.element(find.byType(CustomerTabBar)));
  }

  testWidgets('opens on the given route', (tester) async {
    await tester.pumpWidget(app());

    expect(find.byType(CustomerTabBar), findsOneWidget);
  });

  testWidgets('uses the light theme when the device is in light mode', (
    tester,
  ) async {
    setDeviceBrightness(tester, Brightness.light);
    await tester.pumpWidget(app());

    expect(currentTheme(tester).primaryColor, BrandColors.green);
    expect(currentTheme(tester).scaffoldBackgroundColor, CupertinoColors.white);
  });

  testWidgets(
    'switches to the dark theme when the device changes to dark mode',
    (tester) async {
      setDeviceBrightness(tester, Brightness.light);
      await tester.pumpWidget(app());

      setDeviceBrightness(tester, Brightness.dark);
      await tester.pump();

      expect(currentTheme(tester).primaryColor, BrandColors.darkAccentGreen);
      expect(
        currentTheme(tester).scaffoldBackgroundColor,
        CupertinoColors.black,
      );
    },
  );

  testWidgets('uses the dark theme chosen by the user on a light device', (
    tester,
  ) async {
    setDeviceBrightness(tester, Brightness.light);
    await tester.pumpWidget(app(initialTheme: AppTheme.dark));

    expect(currentTheme(tester).primaryColor, BrandColors.darkAccentGreen);
  });

  testWidgets('uses the light theme chosen by the user on a dark device', (
    tester,
  ) async {
    setDeviceBrightness(tester, Brightness.dark);
    await tester.pumpWidget(app(initialTheme: AppTheme.light));

    expect(currentTheme(tester).primaryColor, BrandColors.green);
  });

  int defaultTextColor(WidgetTester tester) {
    final style = DefaultTextStyle.of(
      tester.element(find.byType(CustomerTabBar)),
    ).style;

    return style.color!.toARGB32();
  }

  testWidgets('the text without its own color, as in the segmented '
      'controls, follows the light theme chosen by the user on a dark device '
      '(RF47, RNF02)', (tester) async {
    setDeviceBrightness(tester, Brightness.dark);
    await tester.pumpWidget(app(initialTheme: AppTheme.light));

    expect(defaultTextColor(tester), CupertinoColors.label.color.toARGB32());
  });

  testWidgets('the text without its own color follows the dark theme chosen '
      'by the user on a light device (RF47, RNF02)', (tester) async {
    setDeviceBrightness(tester, Brightness.light);
    await tester.pumpWidget(app(initialTheme: AppTheme.dark));

    expect(
      defaultTextColor(tester),
      CupertinoColors.label.darkColor.toARGB32(),
    );
  });
}
