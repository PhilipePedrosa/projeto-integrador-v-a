import 'package:conecta/app/conecta_app.dart';
import 'package:conecta/app/customer_tab_bar.dart';
import 'package:conecta/core/presentation/theme/brand_colors.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  void setDeviceBrightness(WidgetTester tester, Brightness brightness) {
    tester.platformDispatcher.platformBrightnessTestValue = brightness;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
  }

  CupertinoThemeData currentTheme(WidgetTester tester) {
    return CupertinoTheme.of(tester.element(find.byType(CustomerTabBar)));
  }

  testWidgets('opens on the given home', (tester) async {
    await tester.pumpWidget(const ConectaApp(home: CustomerTabBar()));

    expect(find.byType(CustomerTabBar), findsOneWidget);
  });

  testWidgets('uses the light theme when the device is in light mode', (
    tester,
  ) async {
    setDeviceBrightness(tester, Brightness.light);
    await tester.pumpWidget(const ConectaApp(home: CustomerTabBar()));

    expect(currentTheme(tester).primaryColor, BrandColors.green);
    expect(currentTheme(tester).scaffoldBackgroundColor, CupertinoColors.white);
  });

  testWidgets(
    'switches to the dark theme when the device changes to dark mode',
    (tester) async {
      setDeviceBrightness(tester, Brightness.light);
      await tester.pumpWidget(const ConectaApp(home: CustomerTabBar()));

      setDeviceBrightness(tester, Brightness.dark);
      await tester.pump();

      expect(currentTheme(tester).primaryColor, BrandColors.darkAccentGreen);
      expect(
        currentTheme(tester).scaffoldBackgroundColor,
        CupertinoColors.black,
      );
    },
  );
}
