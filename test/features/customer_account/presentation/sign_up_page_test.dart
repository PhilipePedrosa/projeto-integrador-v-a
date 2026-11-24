import 'package:conecta/core/domain/session.dart';
import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/customer_account/domain/register_customer.dart';
import 'package:conecta/features/customer_account/domain/registration_errors.dart';
import 'package:conecta/features/customer_account/presentation/sign_up_cubit.dart';
import 'package:conecta/features/customer_account/presentation/sign_up_page.dart';
import 'package:conecta/features/customer_account/presentation/terms.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/customer_account_fakes.dart';
import '../../../support/sign_up_driver.dart';

void main() {
  late FakeCustomerRepository repository;
  late FakeCnpjLookup cnpjLookup;
  late List<Session> signedUp;

  Future<void> pumpPage(
    WidgetTester tester, {
    CupertinoThemeData? theme,
    Exception? cnpjFailure,
  }) async {
    repository = FakeCustomerRepository();
    cnpjLookup = FakeCnpjLookup(failure: cnpjFailure);
    signedUp = [];

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider(
          create: (_) => SignUpCubit(
            registerCustomer: RegisterCustomer(repository),
            postalCodeLookup: FakePostalCodeLookup(),
            cnpjLookup: cnpjLookup,
          ),
          child: SignUpPage(onSignedUp: signedUp.add),
        ),
      ),
    );
  }

  bool isEnabled(WidgetTester tester, String label) {
    return tester
        .widget<CupertinoButton>(find.widgetWithText(CupertinoButton, label))
        .enabled;
  }

  testWidgets('starts on the first of five steps with the CPF field (T07)', (
    tester,
  ) async {
    await pumpPage(tester);

    expect(find.bySemanticsLabel('Etapa 1 de 5'), findsOneWidget);
    expect(find.widgetWithText(CupertinoTextFormFieldRow, 'CPF'), findsOne);
    expect(isEnabled(tester, 'Continuar'), isTrue);
  });

  testWidgets('shows the error below the fields and stays on the step', (
    tester,
  ) async {
    await pumpPage(tester);

    await tester.fill('CPF', '111.111.111-11');
    await tester.tapButton('Continuar');

    expect(find.text('Informe um CPF válido.'), findsOneWidget);
    expect(find.bySemanticsLabel('Etapa 1 de 5'), findsOneWidget);
  });

  testWidgets('keeps the data when the customer goes back', (tester) async {
    await pumpPage(tester);

    await tester.fill('CPF', '529.982.247-25');
    await tester.tapButton('Continuar');
    await tester.tap(find.byType(ConectaBackButton));
    await tester.pumpAndSettle();

    expect(find.text('529.982.247-25'), findsOneWidget);
  });

  testWidgets('fills the address after the postal code (criterion 2, T10)', (
    tester,
  ) async {
    await pumpPage(tester);

    await tester.fill('CPF', '529.982.247-25');
    await tester.tapButton('Continuar');
    await tester.fill('Nome', 'Maria');
    await tester.fill('Sobrenome', 'Souza');
    await tester.tapButton('Continuar');
    await tester.fill('Telefone', '62999998888');
    await tester.fill('E-mail', 'maria@example.com');
    await tester.tapButton('Continuar');
    await tester.fill('CEP', '74000000');
    await tester.pumpAndSettle();

    expect(find.text('Avenida Goiás'), findsOneWidget);
    expect(find.text('Setor Central'), findsOneWidget);
    expect(find.text('Goiânia'), findsOneWidget);
    expect(find.text('GO'), findsOneWidget);
  });

  testWidgets('keeps "Criar conta" disabled until the terms are accepted '
      '(criterion 3, T11)', (tester) async {
    await pumpPage(tester);
    await tester.fillUntilPassword();

    expect(isEnabled(tester, 'Criar conta'), isFalse);

    await tester.tap(find.text('Li e aceito os termos'));
    await tester.pump();

    expect(isEnabled(tester, 'Criar conta'), isTrue);
  });

  testWidgets('leaves the promotions unchecked by default (RN55A)', (
    tester,
  ) async {
    await pumpPage(tester);
    await tester.fillUntilPassword();

    final checkbox = tester.widget<CupertinoCheckbox>(
      find.byWidgetPredicate(
        (widget) =>
            widget is CupertinoCheckbox &&
            widget.semanticLabel == 'Quero receber promoções',
      ),
    );

    expect(checkbox.value, isFalse);
  });

  testWidgets('opens the terms with their version (T12)', (tester) async {
    await pumpPage(tester);
    await tester.fillUntilPassword();

    await tester.tapButton('Ver termos');

    expect(find.text('Termos de uso e política de privacidade'), findsOne);
    expect(find.text('Versão $termsVersion'), findsOneWidget);
    expect(find.text('Promoções'), findsOneWidget);

    await tester.tapButton('OK');

    expect(find.text('Termos de uso e política de privacidade'), findsNothing);
  });

  testWidgets('reports the session once the account is created', (
    tester,
  ) async {
    await pumpPage(tester);
    await tester.fillUntilPassword();

    await tester.tap(find.text('Li e aceito os termos'));
    await tester.pump();
    await tester.tapButton('Criar conta');

    expect(signedUp.single.userId, 'new-user');
    expect(repository.registrations, hasLength(1));
  });

  for (final (name, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets('in the $name theme, the steps meet the contrast and tap '
        'target guidelines', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPage(tester, theme: theme);

      await tester.fill('CPF', '1');
      await tester.tapButton('Continuar');
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      await tester.fill('CPF', '529.982.247-25');
      await tester.tapButton('Continuar');
      await tester.fill('Nome', 'Maria');
      await tester.fill('Sobrenome', 'Souza');
      await tester.tapButton('Continuar');
      await tester.fill('Telefone', '62999998888');
      await tester.fill('E-mail', 'maria@example.com');
      await tester.tapButton('Continuar');
      await tester.fill('CEP', '74000000');
      await tester.pumpAndSettle();
      await tester.tapButton('Continuar');
      await tester.tap(find.text('Li e aceito os termos'));
      await tester.pump();

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    });
  }

  group('company (HU09)', () {
    Future<void> chooseCompany(WidgetTester tester) async {
      await tester.tap(find.text('Pessoa jurídica'));
      await tester.pumpAndSettle();
    }

    testWidgets('asks how to sign up and switches to the CNPJ (T07)', (
      tester,
    ) async {
      await pumpPage(tester);

      expect(find.text('Como você quer se cadastrar?'), findsOneWidget);
      expect(find.text('Pessoa física'), findsOneWidget);

      await chooseCompany(tester);

      expect(find.widgetWithText(CupertinoTextFormFieldRow, 'CNPJ'), findsOne);
      expect(
        find.widgetWithText(CupertinoTextFormFieldRow, 'CPF'),
        findsNothing,
      );
      expect(find.bySemanticsLabel('Etapa 1 de 4'), findsOneWidget);
    });

    testWidgets('shows the company found at the CNPJá (criterion 1)', (
      tester,
    ) async {
      await pumpPage(tester);
      await chooseCompany(tester);

      await tester.fill('CNPJ', '12.ABC.345/01DE-35');
      await tester.pumpAndSettle();

      expect(find.text('Empresa encontrada'), findsOneWidget);
      expect(find.text('Transportes Cerrado Ltda.'), findsOneWidget);
      expect(find.text('Cerrado Log'), findsOneWidget);
      expect(find.text('Ativa'), findsOneWidget);
    });

    testWidgets('goes from the CNPJ straight to the contact', (tester) async {
      await pumpPage(tester);
      await chooseCompany(tester);

      await tester.fill('CNPJ', '12.ABC.345/01DE-35');
      await tester.tapButton('Continuar');

      expect(
        find.widgetWithText(CupertinoTextFormFieldRow, 'Telefone'),
        findsOne,
      );
      expect(find.bySemanticsLabel('Etapa 2 de 4'), findsOneWidget);
    });

    testWidgets('warns in the field and lets the customer try again '
        '(criterion 3)', (tester) async {
      await pumpPage(tester, cnpjFailure: const CnpjServiceUnavailable());
      await chooseCompany(tester);

      await tester.fill('CNPJ', '12.ABC.345/01DE-35');
      await tester.pumpAndSettle();

      expect(
        find.text('Não foi possível consultar o CNPJ. Tente de novo.'),
        findsOneWidget,
      );

      cnpjLookup.failure = null;
      await tester.tapButton('Tentar de novo');

      expect(find.text('Transportes Cerrado Ltda.'), findsOneWidget);
      expect(
        find.widgetWithText(CupertinoButton, 'Tentar de novo'),
        findsNothing,
      );
    });

    for (final (name, theme) in [
      ('light', ConectaTheme.light()),
      ('dark', ConectaTheme.dark()),
    ]) {
      testWidgets('in the $name theme, the company step meets the contrast '
          'and tap target guidelines', (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpPage(
          tester,
          theme: theme,
          cnpjFailure: const CnpjServiceUnavailable(),
        );
        await chooseCompany(tester);

        await tester.fill('CNPJ', '12.ABC.345/01DE-35');
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));

        cnpjLookup.failure = null;
        await tester.tapButton('Tentar de novo');

        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        semantics.dispose();
      });
    }
  });
}
