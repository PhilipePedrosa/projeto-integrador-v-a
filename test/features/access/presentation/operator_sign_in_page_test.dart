import 'package:conecta/core/domain/role.dart';
import 'package:conecta/core/domain/session.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/access/domain/sign_in.dart';
import 'package:conecta/features/access/domain/sign_in_errors.dart';
import 'package:conecta/features/access/presentation/operator_sign_in_cubit.dart';
import 'package:conecta/features/access/presentation/operator_sign_in_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';
import '../../../support/sign_up_driver.dart';

void main() {
  late FakeAuthRepository repository;
  late List<Session> signedIn;

  Future<void> pumpPage(
    WidgetTester tester, {
    Exception? failure,
    CupertinoThemeData? theme,
  }) async {
    repository = FakeAuthRepository(role: Role.attendant, failure: failure);
    signedIn = [];

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider(
          create: (_) => OperatorSignInCubit(
            signIn: SignIn(
              repository,
              FakeStationNetworkVerifier(null),
              FakeCredentialVault(),
            ),
          ),
          child: OperatorSignInPage(
            onSignedIn: (session, _) => signedIn.add(session),
          ),
        ),
      ),
    );
  }

  Future<void> signIn(WidgetTester tester, {String password = '482915'}) async {
    await tester.fill('Usuário', 'ana');
    await tester.fill('Senha', password);
    await tester.tapButton('Entrar');
  }

  testWidgets('shows the user name, the password and "Entrar" (T04)', (
    tester,
  ) async {
    await pumpPage(tester);

    expect(find.widgetWithText(CupertinoTextFormFieldRow, 'Usuário'), findsOne);
    expect(find.widgetWithText(CupertinoTextFormFieldRow, 'Senha'), findsOne);
    expect(find.widgetWithText(CupertinoButton, 'Entrar'), findsOne);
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

  testWidgets('reports the session of the operator', (tester) async {
    await pumpPage(tester);

    await signIn(tester);

    expect(signedIn.single.role, Role.attendant);
  });

  testWidgets('shows the errors below the fields', (tester) async {
    await pumpPage(tester);

    await signIn(tester, password: '48');

    expect(find.text('A senha deve ter 6 números.'), findsOneWidget);
  });

  testWidgets('warns about the sign-in outside the station network', (
    tester,
  ) async {
    await pumpPage(tester, failure: const OutsideStationNetwork());

    await signIn(tester);

    expect(
      find.text('O login precisa ser feito na rede do posto.'),
      findsOneWidget,
    );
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
        failure: const OutsideStationNetwork(),
      );

      await signIn(tester);

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    });
  }
}
