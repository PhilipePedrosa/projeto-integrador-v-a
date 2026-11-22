import 'package:conecta/app/customer_tab_bar.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_dependencies.dart';
import '../support/customer_account_fakes.dart';

void main() {
  late FakeCustomerRepository customers;

  Future<void> openProfile(WidgetTester tester, {bool consent = false}) async {
    customers = FakeCustomerRepository(consent: consent);

    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(customerRepository: customers),
        CupertinoApp(theme: ConectaTheme.light(), home: const CustomerTabBar()),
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
}
