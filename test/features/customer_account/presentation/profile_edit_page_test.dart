import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/customer_account/domain/customer_account.dart';
import 'package:conecta/features/customer_account/domain/manage_account.dart';
import 'package:conecta/features/customer_account/domain/profile_repository.dart';
import 'package:conecta/features/customer_account/presentation/profile_edit_cubit.dart';
import 'package:conecta/features/customer_account/presentation/profile_edit_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/customer_account_fakes.dart';
import '../../../support/sign_up_driver.dart';

void main() {
  late FakeProfileRepository repository;
  late List<SaveOutcome> saved;

  Future<void> pumpPage(
    WidgetTester tester, {
    CustomerAccount? account,
    CupertinoThemeData? theme,
  }) async {
    repository = FakeProfileRepository(account: account);
    saved = [];

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider(
          create: (_) => ProfileEditCubit(
            manageAccount: ManageAccount(repository),
            postalCodeLookup: FakePostalCodeLookup(),
            account: account ?? sampleAccount,
          ),
          child: ProfileEditPage(onSaved: saved.add),
        ),
      ),
    );
  }

  testWidgets('saves the new phone and reports it (HU10 criterion 1, T19)', (
    tester,
  ) async {
    await pumpPage(tester);

    await tester.fill('Telefone', '62988887777');
    await tester.tapButton('Salvar');

    expect(repository.sent.single.phone, '62988887777');
    expect(saved, [SaveOutcome.sent]);
  });

  testWidgets('shows the CPF without a field to change it (HU10 criterion '
      '2)', (tester) async {
    await pumpPage(tester);

    expect(find.text('529.982.247-25'), findsOneWidget);
    expect(
      find.descendant(
        of: find.widgetWithText(CupertinoFormRow, 'CPF'),
        matching: find.byType(EditableText),
      ),
      findsNothing,
    );
  });

  testWidgets('shows the CNPJ and the names of a company without fields to '
      'change them (HU10 criterion 2)', (tester) async {
    await pumpPage(tester, account: sampleCompanyAccount);

    expect(find.text('12.ABC.345/01DE-35'), findsOneWidget);
    expect(find.text('Transportes Cerrado Ltda.'), findsOneWidget);
    expect(
      find.widgetWithText(CupertinoTextFormFieldRow, 'Nome'),
      findsNothing,
    );
  });

  testWidgets('shows why the data was not saved', (tester) async {
    await pumpPage(tester);

    await tester.fill('E-mail', 'maria');
    await tester.tapButton('Salvar');

    expect(find.text('Informe um e-mail válido.'), findsOneWidget);
    expect(saved, isEmpty);
  });

  for (final (name, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets('in the $name theme, the page meets the contrast and tap '
        'target guidelines', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPage(tester, theme: theme);

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    });
  }
}
