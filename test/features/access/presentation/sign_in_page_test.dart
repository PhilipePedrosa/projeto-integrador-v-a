import 'package:conecta/core/domain/session.dart';
import 'package:conecta/core/presentation/components/brand_logo.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/access/domain/sign_in.dart';
import 'package:conecta/features/access/domain/sign_in_errors.dart';
import 'package:conecta/features/access/presentation/sign_in_cubit.dart';
import 'package:conecta/features/access/presentation/sign_in_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';
import '../../../support/sign_up_driver.dart';

void main() {
  late FakeAuthRepository repository;
  late List<Session> signedIn;
  late int createAccountTaps;

  Future<void> pumpPage(
    WidgetTester tester, {
    Exception? failure,
    CupertinoThemeData? theme,
  }) async {
    repository = FakeAuthRepository(failure: failure);
    signedIn = [];
    createAccountTaps = 0;

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider(
          create: (_) => SignInCubit(signIn: SignIn(repository)),
          child: SignInPage(
            onSignedIn: signedIn.add,
            onCreateAccount: () => createAccountTaps++,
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

  for (final (name, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets('in the $name theme, the page meets the contrast and tap '
        'target guidelines', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPage(tester, theme: theme, failure: const InvalidCredentials());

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
