import 'package:conecta/app/conecta_app.dart';
import 'package:conecta/app/routes.dart';
import 'package:conecta/features/access/presentation/sign_in_page.dart';
import 'package:conecta/features/customer_account/presentation/account_cubit.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_dependencies.dart';
import '../support/customer_account_fakes.dart';
import '../support/sign_up_driver.dart';

void main() {
  late FakeCustomerRepository customers;
  late FakeProfileRepository profiles;

  Future<void> openProfile(WidgetTester tester, {bool consent = false}) async {
    customers = FakeCustomerRepository(consent: consent);
    profiles = FakeProfileRepository();

    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(
          customerRepository: customers,
          profileRepository: profiles,
        ),
        const ConectaApp(initialRoute: Routes.customerHome),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Perfil').last);
    await tester.pumpAndSettle();
  }

  bool switchValue(WidgetTester tester) {
    return tester.widget<CupertinoSwitch>(find.byType(CupertinoSwitch)).value;
  }

  testWidgets('HU11 criterion 1: the customer turns on "Receber promoções" '
      'and the server records the authorization', (tester) async {
    await openProfile(tester);

    expect(switchValue(tester), isFalse);

    await tester.ensureVisible(find.byType(CupertinoSwitch));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CupertinoSwitch));
    await tester.pumpAndSettle();

    expect(customers.consentChanges, [true]);
    expect(switchValue(tester), isTrue);
  });

  testWidgets('HU11 criterion 2: the customer turns off "Receber promoções" '
      'and the server records the revocation', (tester) async {
    await openProfile(tester, consent: true);

    expect(switchValue(tester), isTrue);

    await tester.ensureVisible(find.byType(CupertinoSwitch));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CupertinoSwitch));
    await tester.pumpAndSettle();

    expect(customers.consentChanges, [false]);
    expect(switchValue(tester), isFalse);
  });

  testWidgets('HU12 criterion 1: the canceled deletion keeps the account', (
    tester,
  ) async {
    await openProfile(tester);

    await tester.tapButton('Excluir conta');
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(customers.deleted, 0);
    expect(find.text('Receber promoções'), findsOneWidget);
  });

  testWidgets('HU12 criterion 2: the confirmed deletion removes the account '
      'and goes back to the sign-in', (tester) async {
    await openProfile(tester);

    await tester.tapButton('Excluir conta');
    await tester.tap(find.text('Excluir'));
    await tester.pumpAndSettle();

    expect(customers.deleted, 1);
    expect(find.byType(SignInPage), findsOneWidget);
  });

  testWidgets('HU10 criterion 1: the changed phone appears in the Perfil', (
    tester,
  ) async {
    await openProfile(tester);

    await tester.tap(find.text('Editar'));
    await tester.pumpAndSettle();
    await tester.fill('Telefone', '62988887777');
    await tester.tapButton('Salvar');

    expect(find.text('Perfil'), findsWidgets);
    expect(find.text('(62) 98888-7777'), findsOneWidget);
  });

  testWidgets('HU10 criterion 2: the CPF cannot be changed', (tester) async {
    await openProfile(tester);

    await tester.tap(find.text('Editar'));
    await tester.pumpAndSettle();

    expect(find.text('529.982.247-25'), findsOneWidget);
    expect(
      find.descendant(
        of: find.widgetWithText(CupertinoFormRow, 'CPF'),
        matching: find.byType(EditableText),
      ),
      findsNothing,
    );
  });

  testWidgets('HU10 criterion 3: the change made without the connection '
      'waits in the queue and goes when the connection comes back', (
    tester,
  ) async {
    await openProfile(tester);
    profiles.offline = true;

    await tester.tap(find.text('Editar'));
    await tester.pumpAndSettle();
    await tester.fill('Telefone', '62988887777');
    await tester.tapButton('Salvar');

    expect(profiles.queued, hasLength(1));
    expect(find.text('(62) 98888-7777'), findsOneWidget);
    expect(
      find.textContaining(
        'A alteração vai ser enviada quando a conexão voltar.',
      ),
      findsOneWidget,
    );

    profiles.offline = false;
    await tester.pump(AccountCubit.defaultRetryInterval);
    await tester.pumpAndSettle();

    expect(profiles.sent, hasLength(1));
    expect(
      find.textContaining(
        'A alteração vai ser enviada quando a conexão voltar.',
      ),
      findsNothing,
    );
  });
}
