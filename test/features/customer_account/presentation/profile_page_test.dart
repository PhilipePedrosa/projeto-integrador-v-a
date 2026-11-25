import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/access/domain/sign_out.dart';
import 'package:conecta/features/customer_account/domain/customer_account.dart';
import 'package:conecta/features/customer_account/domain/delete_account.dart';
import 'package:conecta/features/customer_account/domain/manage_account.dart';
import 'package:conecta/features/customer_account/domain/manage_marketing_consent.dart';
import 'package:conecta/features/customer_account/domain/profile_changes.dart';
import 'package:conecta/features/customer_account/presentation/account_cubit.dart';
import 'package:conecta/features/customer_account/presentation/marketing_consent_cubit.dart';
import 'package:conecta/features/customer_account/presentation/profile_cubit.dart';
import 'package:conecta/features/customer_account/presentation/profile_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';
import '../../../support/customer_account_fakes.dart';
import '../../../support/sign_up_driver.dart';
import '../../../support/text_color.dart';

void main() {
  late FakeAuthRepository repository;
  late FakeCustomerRepository customers;
  late FakeProfileRepository profiles;
  late List<CustomerAccount> edited;
  late int signedOut;

  Future<void> pumpPage(
    WidgetTester tester, {
    CupertinoThemeData? theme,
    CustomerAccount? account,
    bool offline = false,
  }) async {
    repository = FakeAuthRepository();
    customers = FakeCustomerRepository();
    profiles = FakeProfileRepository(account: account)..offline = offline;
    edited = [];
    signedOut = 0;

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (_) => ProfileCubit(
                signOut: SignOut(
                  repository,
                  FakeCredentialVault(events: repository.events),
                  FakeLocalCache(repository.events),
                ),
                deleteAccount: DeleteAccount(
                  customers,
                  FakeCredentialVault(events: repository.events),
                  FakeLocalCache(repository.events),
                ),
              ),
            ),
            BlocProvider(
              create: (_) => MarketingConsentCubit(
                manageMarketingConsent: ManageMarketingConsent(customers),
              )..load(),
            ),
            BlocProvider(
              create: (_) =>
                  AccountCubit(manageAccount: ManageAccount(profiles))..start(),
            ),
          ],
          child: ProfilePage(
            onSignedOut: () => signedOut++,
            onEdit: edited.add,
          ),
        ),
      ),
    );
  }

  testWidgets('signs out from "Sair", painted in red, and reports it (T18, '
      'telas, principle 4)', (tester) async {
    await pumpPage(tester);
    await tester.pumpAndSettle();

    expect(
      textColorOf(tester, 'Sair'),
      ConectaTheme.errorColor.color.toARGB32(),
    );

    await tester.tapButton('Sair');

    expect(repository.events, ['sign out', 'delete credential', 'clear cache']);
    expect(signedOut, 1);
  });

  testWidgets('shows the name, the date of the account and the data of a '
      'person (T18, RN62)', (tester) async {
    await pumpPage(tester);
    await tester.pumpAndSettle();

    expect(find.text('Maria Souza'), findsOneWidget);
    expect(find.text('Pontuando desde 2 de setembro de 2026'), findsOneWidget);
    expect(find.text('529.982.247-25'), findsOneWidget);
    expect(find.text('(62) 99999-8888'), findsOneWidget);
    expect(find.text('maria@example.com'), findsOneWidget);
    expect(
      find.text('Avenida Goiás, Setor Central, Goiânia, GO, 74000-000'),
      findsOneWidget,
    );
  });

  testWidgets('shows the trade name and the CNPJ of a company (T18)', (
    tester,
  ) async {
    await pumpPage(tester, account: sampleCompanyAccount);
    await tester.pumpAndSettle();

    expect(find.text('Cerrado Fretes'), findsOneWidget);
    expect(find.text('Transportes Cerrado Ltda.'), findsOneWidget);
    expect(find.text('12.ABC.345/01DE-35'), findsOneWidget);
  });

  testWidgets('opens the edition from "Editar" (T19)', (tester) async {
    await pumpPage(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Editar'));

    expect(edited.single, sampleAccount);
  });

  testWidgets('tells that a change waits for the connection (HU10 criterion '
      '3)', (tester) async {
    await pumpPage(tester, offline: true);
    await tester.pumpAndSettle();
    await profiles.save(
      ProfileChanges(
        phone: '62988887777',
        email: 'maria@example.com',
        address: sampleAccount.profile.address!,
      ),
    );
    await tester
        .element(find.byType(ProfilePage))
        .read<AccountCubit>()
        .refresh();
    await tester.pumpAndSettle();

    expect(find.text('(62) 98888-7777'), findsOneWidget);
    expect(
      find.text(
        'A alteração vai ser enviada quando a conexão voltar. Última '
        'sincronização em 30/11/2026 às 19h05.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('authorizes and revokes the promotions from the switch (HU11 '
      'criteria 1 and 2)', (tester) async {
    await pumpPage(tester);
    await tester.pumpAndSettle();

    expect(find.text('Receber promoções'), findsOneWidget);
    expect(
      find.text(
        'O posto pode usar os seus dados para enviar promoções. Você pode '
        'mudar essa escolha quando quiser.',
      ),
      findsOneWidget,
    );

    await tester.ensureVisible(find.byType(CupertinoSwitch));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CupertinoSwitch));
    await tester.pumpAndSettle();

    expect(customers.consentChanges, [true]);
    expect(
      tester.widget<CupertinoSwitch>(find.byType(CupertinoSwitch)).value,
      isTrue,
    );

    await tester.ensureVisible(find.byType(CupertinoSwitch));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CupertinoSwitch));
    await tester.pumpAndSettle();

    expect(customers.consentChanges, [true, false]);
  });

  testWidgets('asks for the confirmation before deleting the account (T20, '
      'RN64)', (tester) async {
    await pumpPage(tester);
    await tester.pumpAndSettle();

    await tester.tapButton('Excluir conta');

    expect(find.text('Excluir conta?'), findsOneWidget);
    expect(
      find.text(
        'Os seus pontos, a sua litragem e os seus descontos serão apagados de '
        'forma definitiva. Essa ação não pode ser desfeita.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('keeps the account when the deletion is canceled (HU12 '
      'criterion 1)', (tester) async {
    await pumpPage(tester);
    await tester.pumpAndSettle();

    await tester.tapButton('Excluir conta');
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(customers.deleted, 0);
    expect(signedOut, 0);
  });

  testWidgets('deletes the account after the confirmation and leaves the '
      'profile (HU12 criterion 2)', (tester) async {
    await pumpPage(tester);
    await tester.pumpAndSettle();

    await tester.tapButton('Excluir conta');
    await tester.tap(find.text('Excluir'));
    await tester.pumpAndSettle();

    expect(customers.deleted, 1);
    expect(signedOut, 1);
  });

  for (final (name, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets('in the $name theme, the page meets the contrast and tap '
        'target guidelines', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPage(tester, theme: theme);
      await tester.pumpAndSettle();

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    });
  }
}
