import 'package:conecta/app/conecta_app.dart';
import 'package:conecta/app/routes.dart';
import 'package:conecta/features/access/presentation/sign_in_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_dependencies.dart';
import '../support/customer_account_fakes.dart';
import '../support/sign_up_driver.dart';

void main() {
  late FakeCustomerRepository customers;

  Future<void> openProfile(WidgetTester tester, {bool consent = false}) async {
    customers = FakeCustomerRepository(consent: consent);

    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(customerRepository: customers),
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

    await tester.tap(find.byType(CupertinoSwitch));
    await tester.pumpAndSettle();

    expect(customers.consentChanges, [true]);
    expect(switchValue(tester), isTrue);
  });

  testWidgets('HU11 criterion 2: the customer turns off "Receber promoções" '
      'and the server records the revocation', (tester) async {
    await openProfile(tester, consent: true);

    expect(switchValue(tester), isTrue);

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
}
