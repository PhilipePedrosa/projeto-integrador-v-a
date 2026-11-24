import 'package:conecta/app/conecta_app.dart';
import 'package:conecta/app/customer_tab_bar.dart';
import 'package:conecta/app/routes.dart';
import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/features/customer_account/domain/registration_errors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../support/app_dependencies.dart';
import '../support/customer_account_fakes.dart';
import '../support/sign_up_driver.dart';

void main() {
  Future<FakeCustomerRepository> pumpEntry(
    WidgetTester tester, {
    Exception? failure,
  }) async {
    final repository = FakeCustomerRepository(failure: failure);

    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(customerRepository: repository),
        const ConectaApp(initialRoute: Routes.signUp),
      ),
    );

    return repository;
  }

  Future<void> createAccount(WidgetTester tester) async {
    await tester.fillUntilPassword();
    await tester.tap(find.text('Li e aceito os termos'));
    await tester.pump();
    await tester.tapButton('Criar conta');
  }

  testWidgets('HU08 criterion 1: a new customer finishes the steps and the '
      'app opens the Saldo tab', (tester) async {
    final repository = await pumpEntry(tester);

    await createAccount(tester);

    expect(repository.registrations, hasLength(1));
    expect(find.byType(CustomerTabBar), findsOneWidget);
    expect(
      tester.widget<GlassTabBar>(find.byType(GlassTabBar)).selectedIndex,
      0,
    );
    expect(find.byType(ConectaBackButton), findsNothing);
  });

  testWidgets('HU08 criterion 4: the app tells that the CPF already has an '
      'account and stays on the sign-up', (tester) async {
    await pumpEntry(tester, failure: const AccountAlreadyExists());

    await createAccount(tester);

    expect(find.text('Já existe uma conta para este CPF.'), findsOneWidget);
    expect(find.byType(CustomerTabBar), findsNothing);
  });
}
