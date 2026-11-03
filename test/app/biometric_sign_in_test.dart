import 'package:conecta/app/conecta_app.dart';
import 'package:conecta/app/customer_tab_bar.dart';
import 'package:conecta/app/routes.dart';
import 'package:conecta/features/access/domain/biometric_preference.dart';
import 'package:conecta/features/access/domain/sign_in_errors.dart';
import 'package:conecta/features/access/domain/stored_login.dart';
import 'package:conecta/features/access/presentation/sign_in_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/access_fakes.dart';
import '../support/app_dependencies.dart';
import '../support/sign_up_driver.dart';

void main() {
  const login = StoredLogin(identifier: '52998224725', password: '482915');
  late FakeAuthRepository auth;
  late FakePreferencesRepository preferences;
  late FakeCredentialVault vault;
  late FakeBiometricAuthenticator authenticator;

  Future<void> openApp(
    WidgetTester tester, {
    BiometricPreference preference = BiometricPreference.notOffered,
    StoredLogin? stored,
    Exception? failure,
    String initialRoute = Routes.signIn,
  }) async {
    auth = FakeAuthRepository(failure: failure);
    preferences = FakePreferencesRepository(biometrics: preference);
    vault = FakeCredentialVault(login: stored, events: auth.events);
    authenticator = FakeBiometricAuthenticator();

    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(
          authRepository: auth,
          preferencesRepository: preferences,
          credentialVault: vault,
          biometricAuthenticator: authenticator,
        ),
        ConectaApp(initialRoute: initialRoute),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> signInWithPassword(WidgetTester tester) async {
    await tester.fill('CPF ou CNPJ', '529.982.247-25');
    await tester.fill('Senha', '482915');
    await tester.tapButton('Entrar');
  }

  testWidgets('HU06 criterion 1: after the first sign-in with the password on '
      'the device, the app offers the biometrics (T06)', (tester) async {
    await openApp(tester);

    await signInWithPassword(tester);

    expect(find.text('Entrar com Face ID?'), findsOneWidget);

    await tester.tap(find.text('Usar'));
    await tester.pumpAndSettle();

    expect(vault.login?.identifier, '52998224725');
    expect(find.byType(CustomerTabBar), findsOneWidget);
  });

  testWidgets('HU06 criterion 2: with the biometrics accepted, the app signs '
      'in without asking for the password', (tester) async {
    await openApp(
      tester,
      preference: BiometricPreference.enabled,
      stored: login,
    );

    await tester.tapButton('Entrar com Face ID');

    expect(authenticator.prompts, 1);
    expect(auth.attempts, [('52998224725', '482915')]);
    expect(find.byType(CustomerTabBar), findsOneWidget);
  });

  testWidgets('HU06 criterion 3: when the server refuses the kept password, '
      'the app deletes it and asks for the password', (tester) async {
    await openApp(
      tester,
      preference: BiometricPreference.enabled,
      stored: login,
      failure: const InvalidCredentials(),
    );

    await tester.tapButton('Entrar com Face ID');

    expect(vault.login, isNull);
    expect(
      find.text(
        'A senha mudou. Entre com a senha para usar a biometria de novo.',
      ),
      findsOneWidget,
    );
    expect(
      find.widgetWithText(CupertinoButton, 'Entrar com Face ID'),
      findsNothing,
    );
    expect(find.byType(SignInPage), findsOneWidget);
  });

  testWidgets('HU06 criterion 4: after the user turns the biometrics off in '
      'Ajustes, the button does not appear on the sign-in', (tester) async {
    await openApp(
      tester,
      preference: BiometricPreference.enabled,
      stored: login,
      initialRoute: Routes.customerHome,
    );
    await tester.tap(find.text('Ajustes').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(CupertinoSwitch));
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(
          authRepository: auth,
          preferencesRepository: preferences,
          credentialVault: vault,
          biometricAuthenticator: authenticator,
        ),
        const ConectaApp(initialRoute: Routes.signIn, key: ValueKey('again')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SignInPage), findsOneWidget);
    expect(find.textContaining('Entrar com'), findsNothing);
  });
}
