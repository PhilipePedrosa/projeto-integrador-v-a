import 'package:conecta/app/conecta_app.dart';
import 'package:conecta/app/customer_tab_bar.dart';
import 'package:conecta/app/routes.dart';
import 'package:conecta/core/presentation/theme/brand_colors.dart';
import 'package:conecta/features/access/domain/app_theme.dart';
import 'package:conecta/features/access/presentation/sign_in_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/access_fakes.dart';
import '../support/app_dependencies.dart';

void main() {
  late FakeAuthRepository auth;
  late FakePreferencesRepository preferences;
  late FakeLinkOpener linkOpener;

  setUp(() {
    auth = FakeAuthRepository();
    preferences = FakePreferencesRepository();
    linkOpener = FakeLinkOpener();
  });

  Future<void> openApp(WidgetTester tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(
          authRepository: auth,
          preferencesRepository: preferences,
          linkOpener: linkOpener,
        ),
        ConectaApp(
          initialRoute: Routes.customerHome,
          initialTheme: await preferences.theme(),
        ),
      ),
    );
  }

  Future<void> openTab(WidgetTester tester, String label) async {
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  Color primaryColor(WidgetTester tester) {
    return CupertinoTheme.of(tester.element(find.byType(CustomerTabBar)))
        .primaryColor;
  }

  testWidgets('HU07 criterion 1: the customer chooses "Escuro" and the app '
      'keeps the dark theme after it is closed', (tester) async {
    await openApp(tester);
    await openTab(tester, 'Ajustes');

    await tester.tap(find.text('Escuro'));
    await tester.pumpAndSettle();

    expect(primaryColor(tester), BrandColors.darkAccentGreen);
    expect(preferences.stored, AppTheme.dark);

    await tester.pumpWidget(const SizedBox.shrink());
    await openApp(tester);

    expect(primaryColor(tester), BrandColors.darkAccentGreen);
  });

  testWidgets('HU07 criterion 2: the customer taps "Sair" and the app goes '
      'back to the sign-in and clears the local cache', (tester) async {
    await openApp(tester);
    await openTab(tester, 'Perfil');

    await tester.tap(find.widgetWithText(CupertinoButton, 'Sair'));
    await tester.pumpAndSettle();

    expect(find.byType(SignInPage), findsOneWidget);
    expect(find.byType(CustomerTabBar), findsNothing);
    expect(auth.events, ['sign out', 'delete credential', 'clear cache']);
  });

  testWidgets('HU07 criterion 3: the developer link opens only after "Abrir" '
      'in the warning', (tester) async {
    await openApp(tester);
    await openTab(tester, 'Ajustes');

    await tester.tap(find.text('Desenvolvido por Philipe Pedrosa'));
    await tester.pumpAndSettle();

    expect(find.byType(CupertinoAlertDialog), findsOneWidget);
    expect(linkOpener.opened, isEmpty);

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    expect(linkOpener.opened, [Uri.parse('https://github.com/philipepedrosa')]);
  });
}
