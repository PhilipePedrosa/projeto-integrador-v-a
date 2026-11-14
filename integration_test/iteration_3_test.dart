import 'package:conecta/app/admin_tab_bar.dart';
import 'package:conecta/app/conecta_app.dart';
import 'package:conecta/app/customer_tab_bar.dart';
import 'package:conecta/app/routes.dart';
import 'package:conecta/core/domain/role.dart';
import 'package:conecta/features/customer_account/domain/account_holder.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/support/access_fakes.dart';
import '../test/support/app_dependencies.dart';
import '../test/support/catalog_fakes.dart';
import '../test/support/customer_account_fakes.dart';
import '../test/support/sales_import_fakes.dart';
import '../test/support/sign_up_driver.dart';
import '../test/support/wallet_fakes.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> openTab(WidgetTester tester, String label) async {
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  testWidgets('a company signs up with an alphanumeric CNPJ and lands on '
      'Saldo (HU09)', (tester) async {
    final customers = FakeCustomerRepository();

    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(customerRepository: customers),
        const ConectaApp(initialRoute: Routes.signIn),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tapButton('Criar conta');
    await tester.tap(find.text('Pessoa jurídica'));
    await tester.pumpAndSettle();
    await tester.fill('CNPJ', '12.ABC.345/01DE-35');
    await tester.pumpAndSettle();

    expect(find.text('Transportes Cerrado Ltda.'), findsOneWidget);

    await tester.tapButton('Continuar');
    await tester.fill('Telefone', '62999998888');
    await tester.fill('E-mail', 'frota@example.com');
    await tester.tapButton('Continuar');
    await tester.fill('CEP', '74000000');
    await tester.pumpAndSettle();
    await tester.tapButton('Continuar');
    await tester.fill('Senha', '482915');
    await tester.fill('Confirmação', '482915');
    await tester.tap(find.text('Li e aceito os termos'));
    await tester.pump();
    await tester.tapButton('Criar conta');

    expect(customers.registrations.single.holder, isA<CompanyHolder>());
    expect(find.byType(CustomerTabBar), findsOneWidget);
  });

  testWidgets('a customer checks the balance, the history, the refuelings '
      'and the progress of the discounts (HU13, HU14 and HU15)', (
    tester,
  ) async {
    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(
          authRepository: FakeAuthRepository(role: Role.customer),
          walletRepository: FakeWalletRepository(stored: sampleWallet),
          catalogRepository: FakeCatalogRepository(
            [gasoline],
            [product('Lavagem simples', '80')],
            [everyTwoHundredLiters],
          ),
        ),
        const CupertinoApp(home: CustomerTabBar()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('248,50'), findsOneWidget);
    expect(find.text('291,00 L'), findsOneWidget);
    expect(find.text('Desconto conquistado'), findsOneWidget);

    await tester.tap(find.text('Abastecimentos'));
    await tester.pumpAndSettle();

    expect(find.text('38,20 L a R\$ 6,29'), findsOneWidget);

    await openTab(tester, 'Loja');

    expect(find.text('248,50 pontos'), findsOneWidget);
    expect(find.text('Faltam 147,20 L'), findsOneWidget);
    expect(find.text('Disponível'), findsOneWidget);
  });

  testWidgets('an administrator imports a spreadsheet of sales and reads '
      'its summary (HU23)', (tester) async {
    final imports = FakeSalesImportRepository();

    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(
          salesImportRepository: imports,
          salesSheetPicker: FakeSalesSheetPicker(pickedSheet),
          salesSheetReader: FakeSalesSheetReader(),
        ),
        const CupertinoApp(home: AdminTabBar()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Importação de vendas'));
    await tester.pumpAndSettle();
    await tester.tapButton('Escolher planilha');
    await tester.tapButton('Importar');

    expect(find.text('Importação concluída'), findsOneWidget);
    expect(find.text('312'), findsOneWidget);

    await tester.tapButton('Concluir');

    expect(imports.imported, [sampleSheet]);
    expect(find.text('Gestão'), findsOneWidget);
  });
}
