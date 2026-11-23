import 'package:conecta/core/domain/role.dart';
import 'package:conecta/core/domain/session.dart';
import 'package:conecta/core/presentation/components/brand_logo.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/access/domain/biometric_kind.dart';
import 'package:conecta/features/access/domain/biometric_preference.dart';
import 'package:conecta/features/access/domain/check_station_network.dart';
import 'package:conecta/features/access/domain/enter_hot_petro_mode.dart';
import 'package:conecta/features/access/domain/network_proof.dart';
import 'package:conecta/features/access/domain/sign_in.dart';
import 'package:conecta/features/access/domain/sign_in_errors.dart';
import 'package:conecta/features/access/domain/sign_in_with_biometrics.dart';
import 'package:conecta/features/access/domain/stored_login.dart';
import 'package:conecta/features/access/presentation/sign_in_cubit.dart';
import 'package:conecta/features/access/presentation/sign_in_page.dart';
import 'package:conecta/features/access/presentation/sign_in_state.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';
import '../../../support/sign_up_driver.dart';

void main() {
  late FakeAuthRepository repository;
  late List<Session> signedIn;
  late int createAccountTaps;
  late int operatorSignInTaps;

  Future<void> pumpPage(
    WidgetTester tester, {
    Exception? failure,
    CupertinoThemeData? theme,
    NetworkProof? proof,
    BiometricPreference biometrics = BiometricPreference.notOffered,
    BiometricKind kind = BiometricKind.faceId,
  }) async {
    repository = FakeAuthRepository(failure: failure);
    signedIn = [];
    createAccountTaps = 0;
    operatorSignInTaps = 0;

    final verifier = FakeStationNetworkVerifier(proof);
    final vault = FakeCredentialVault(
      login: const StoredLogin(identifier: '52998224725', password: '482915'),
    );
    final signIn = SignIn(repository, verifier, vault);

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider(
          create: (_) =>
              SignInCubit(
                  signIn: signIn,
                  enterHotPetroMode: EnterHotPetroMode(repository, verifier),
                  checkStationNetwork: CheckStationNetwork(verifier, vault),
                  signInWithBiometrics: SignInWithBiometrics(
                    signIn,
                    vault,
                    FakeBiometricAuthenticator(kind: kind),
                    FakePreferencesRepository(biometrics: biometrics),
                  ),
                )
                ..checkStationNetwork()
                ..checkBiometrics(),
          child: SignInPage(
            onSignedIn: (session, _) => signedIn.add(session),
            onCreateAccount: () => createAccountTaps++,
            onOperatorSignIn: () => operatorSignInTaps++,
          ),
        ),
      ),
    );
  }

  Future<void> signIn(WidgetTester tester, String password) async {
    await tester.fill('CPF ou CNPJ', '529.982.247-25');
    await tester.fill('Senha', password);
    await tester.tapButton('Entrar');
  }

  testWidgets('shows the logo, the fields, "Entrar" and "Criar conta" (T02)', (
    tester,
  ) async {
    await pumpPage(tester);

    expect(find.byType(BrandLogo, skipOffstage: false), findsOneWidget);
    expect(
      find.widgetWithText(CupertinoTextFormFieldRow, 'CPF ou CNPJ'),
      findsOne,
    );
    expect(find.widgetWithText(CupertinoTextFormFieldRow, 'Senha'), findsOne);
    expect(find.widgetWithText(CupertinoButton, 'Entrar'), findsOne);
    expect(find.widgetWithText(CupertinoButton, 'Criar conta'), findsOne);
  });

  testWidgets('opens the password field with the number keyboard (RN15)', (
    tester,
  ) async {
    await pumpPage(tester);

    final field = tester.widget<EditableText>(
      find.descendant(
        of: find.widgetWithText(CupertinoTextFormFieldRow, 'Senha'),
        matching: find.byType(EditableText),
      ),
    );

    expect(field.keyboardType, TextInputType.number);
    expect(field.obscureText, isTrue);
  });

  testWidgets('reports the session after the sign-in', (tester) async {
    await pumpPage(tester);

    await signIn(tester, '482915');

    expect(signedIn.single.userId, 'customer-1');
  });

  testWidgets('shows the password error below the field (criterion 2)', (
    tester,
  ) async {
    await pumpPage(tester);

    await signIn(tester, '4829');

    expect(find.text('A senha deve ter 6 números.'), findsOneWidget);
    expect(repository.attempts, isEmpty);
  });

  testWidgets('shows the time left of the lock below the fields '
      '(criterion 3)', (tester) async {
    final lockEnd = DateTime.now().add(const Duration(minutes: 15));
    await pumpPage(tester, failure: SignInLocked(lockEnd));

    await signIn(tester, '482915');

    expect(find.textContaining('Tente de novo em 15 min.'), findsOneWidget);
  });

  testWidgets('opens the sign-up from "Criar conta"', (tester) async {
    await pumpPage(tester);

    await tester.tapButton('Criar conta');

    expect(createAccountTaps, 1);
  });

  testWidgets('shows the "Cliente / Operador" control on the station network '
      '(HU02 criterion 1, RN18)', (tester) async {
    await pumpPage(
      tester,
      proof: const NetworkProof(nonce: 'nonce', signature: 'signature'),
    );
    await tester.pump();

    expect(find.byType(CupertinoSlidingSegmentedControl<AccessMode>), findsOne);
    expect(find.text('Cliente'), findsOneWidget);
    expect(find.text('Operador'), findsOneWidget);
  });

  testWidgets('shows only the customer access, without any warning, outside '
      'the station network (HU02 criterion 2)', (tester) async {
    await pumpPage(tester);
    await tester.pump();

    expect(
      find.byType(CupertinoSlidingSegmentedControl<AccessMode>),
      findsNothing,
    );
    expect(find.byType(Text), findsNWidgets(4));
  });

  testWidgets('shows the operator access when "Operador" is chosen (T03, '
      'RF05)', (tester) async {
    await pumpPage(
      tester,
      proof: const NetworkProof(nonce: 'nonce', signature: 'signature'),
    );
    await tester.pump();

    await tester.tap(find.text('Operador'));
    await tester.pumpAndSettle();

    expect(
      find.widgetWithText(CupertinoTextFormFieldRow, 'CPF ou CNPJ'),
      findsNothing,
    );
    expect(find.text('Modo Hot Petro'), findsOneWidget);
    expect(find.text('Resgate de pontos'), findsOneWidget);

    await tester.tap(find.text('Entrar como operador'));
    await tester.pumpAndSettle();

    expect(operatorSignInTaps, 1);
  });

  testWidgets('enters the Hot Petro Mode from the operator access (HU34 '
      'criterion 1, T03)', (tester) async {
    await pumpPage(
      tester,
      proof: const NetworkProof(nonce: 'nonce', signature: 'signature'),
    );
    await tester.pump();
    await tester.tap(find.text('Operador'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Modo Hot Petro'));
    await tester.pumpAndSettle();

    expect(signedIn.single.role, Role.station);
  });

  group('biometrics (T02)', () {
    for (final (kind, label) in [
      (BiometricKind.faceId, 'Entrar com Face ID'),
      (BiometricKind.touchId, 'Entrar com Touch ID'),
      (BiometricKind.deviceBiometrics, 'Entrar com a biometria'),
    ]) {
      testWidgets('shows "$label" when the biometrics is active', (
        tester,
      ) async {
        await pumpPage(
          tester,
          biometrics: BiometricPreference.enabled,
          kind: kind,
        );
        await tester.pumpAndSettle();

        expect(find.widgetWithText(CupertinoButton, label), findsOneWidget);
      });
    }

    testWidgets('signs in with the biometrics', (tester) async {
      await pumpPage(tester, biometrics: BiometricPreference.enabled);
      await tester.pumpAndSettle();

      await tester.tapButton('Entrar com Face ID');

      expect(signedIn.single.userId, 'customer-1');
    });

    testWidgets('hides the biometrics when it is inactive', (tester) async {
      await pumpPage(tester, biometrics: BiometricPreference.disabled);
      await tester.pumpAndSettle();

      expect(find.textContaining('Entrar com'), findsNothing);
    });
  });

  for (final (name, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets('in the $name theme, the page meets the contrast and tap '
        'target guidelines', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPage(
        tester,
        theme: theme,
        failure: const InvalidCredentials(),
        biometrics: BiometricPreference.enabled,
      );

      await signIn(tester, '4829');
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      await signIn(tester, '482915');
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    });
  }
}
