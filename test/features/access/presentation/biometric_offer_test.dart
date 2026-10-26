import 'package:conecta/features/access/domain/biometric_kind.dart';
import 'package:conecta/features/access/domain/biometric_preference.dart';
import 'package:conecta/features/access/domain/remember_login.dart';
import 'package:conecta/features/access/domain/stored_login.dart';
import 'package:conecta/features/access/presentation/biometric_offer.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';

void main() {
  const login = StoredLogin(identifier: '52998224725', password: '482915');
  late FakePreferencesRepository preferences;
  late FakeCredentialVault vault;
  late bool finished;

  Future<void> pumpOffer(
    WidgetTester tester, {
    BiometricPreference preference = BiometricPreference.notOffered,
    BiometricKind kind = BiometricKind.faceId,
    CupertinoThemeData? theme,
  }) async {
    preferences = FakePreferencesRepository(biometrics: preference);
    vault = FakeCredentialVault();
    finished = false;

    final remember = RememberLogin(
      preferences,
      vault,
      FakeBiometricAuthenticator(kind: kind),
    );

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: Builder(
          builder: (context) => CupertinoButton(
            onPressed: () async {
              await offerBiometrics(context, remember, login);
              finished = true;
            },
            child: const Text('Entrar'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
  }

  testWidgets('offers the biometrics after the first sign-in with the '
      'password (T06, HU06 criterion 1)', (tester) async {
    await pumpOffer(tester);

    expect(find.byType(CupertinoAlertDialog), findsOneWidget);
    expect(find.text('Entrar com Face ID?'), findsOneWidget);
    expect(find.text('Agora não'), findsOneWidget);
    expect(find.text('Usar'), findsOneWidget);
    expect(finished, isFalse);
  });

  testWidgets('names the biometrics of the device in the offer', (
    tester,
  ) async {
    await pumpOffer(tester, kind: BiometricKind.deviceBiometrics);

    expect(find.text('Entrar com a biometria?'), findsOneWidget);
  });

  testWidgets('keeps the login after "Usar"', (tester) async {
    await pumpOffer(tester);

    await tester.tap(find.text('Usar'));
    await tester.pumpAndSettle();

    expect(vault.login?.identifier, '52998224725');
    expect(preferences.biometrics, BiometricPreference.enabled);
    expect(finished, isTrue);
  });

  testWidgets('records the refusal after "Agora não"', (tester) async {
    await pumpOffer(tester);

    await tester.tap(find.text('Agora não'));
    await tester.pumpAndSettle();

    expect(vault.login, isNull);
    expect(preferences.biometrics, BiometricPreference.disabled);
    expect(finished, isTrue);
  });

  testWidgets('does not offer again and updates the kept login', (
    tester,
  ) async {
    await pumpOffer(tester, preference: BiometricPreference.enabled);

    expect(find.byType(CupertinoAlertDialog), findsNothing);
    expect(vault.login?.password, '482915');
    expect(finished, isTrue);
  });

  for (final (name, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets('in the $name theme, the offer meets the contrast and tap '
        'target guidelines', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpOffer(tester, theme: theme);

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      semantics.dispose();
    });
  }
}
