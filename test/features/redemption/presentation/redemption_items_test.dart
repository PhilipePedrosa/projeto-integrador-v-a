import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/catalog/domain/get_products.dart';
import 'package:conecta/features/redemption/domain/nearby_customer.dart';
import 'package:conecta/features/redemption/domain/redemption_errors.dart';
import 'package:conecta/features/redemption/domain/request_redemption.dart';
import 'package:conecta/features/redemption/presentation/redemption_items_cubit.dart';
import 'package:conecta/features/redemption/presentation/redemption_items_page.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/catalog_fakes.dart';
import '../../../support/redemption_fakes.dart';
import '../../../support/sign_up_driver.dart';

void main() {
  final customer = NearbyCustomer(
    token: mariaToken,
    name: maria.name,
    discounts: maria.discounts,
    signal: -60,
  );
  final products = [
    product('Lavagem simples', '80'),
    product('Aromatizante', '30'),
  ];

  late FakeRedemptionRepository repository;
  late List<(String, Decimal)> sent;

  Future<void> pumpPage(
    WidgetTester tester, {
    Exception? failure,
    CupertinoThemeData? theme,
  }) async {
    repository = FakeRedemptionRepository()..requestFailure = failure;
    sent = [];

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider(
          create: (_) => RedemptionItemsCubit(
            getProducts: GetProducts(FakeCatalogRepository([], products)),
            requestRedemption: RequestRedemption(repository),
            operator: joao,
            customer: customer,
          )..load(),
          child: RedemptionItemsPage(
            customer: customer,
            onSent: (id, total) => sent.add((id, total)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> add(WidgetTester tester, String name) async {
    await tester.tap(find.bySemanticsLabel('Mais 1 $name'));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the discounts of the customer and the products (T30)', (
    tester,
  ) async {
    await pumpPage(tester);

    expect(find.text('Maria S.'), findsOneWidget);
    expect(find.text('Descontos do cliente'), findsOneWidget);
    expect(find.text('Desconto de R\$ 20,00'), findsOneWidget);
    expect(find.text('Gasolina comum, válido até 15/11/2026'), findsOneWidget);
    expect(find.text('Produtos'), findsOneWidget);
    expect(find.text('Lavagem simples'), findsOneWidget);
    expect(find.text('80,00 pts'), findsOneWidget);
    expect(find.text('Aromatizante'), findsOneWidget);
  });

  testWidgets('never shows the balance of the customer (HU31 criterion 2, '
      'RN38)', (tester) async {
    await pumpPage(tester);

    expect(find.textContaining('Saldo'), findsNothing);
    expect(find.textContaining('saldo'), findsNothing);
  });

  testWidgets('adds up the total and sends the items to the customer '
      '(HU31 criterion 1)', (tester) async {
    await pumpPage(tester);

    expect(
      tester
          .widget<CupertinoButton>(
            find.widgetWithText(CupertinoButton, 'Enviar ao cliente'),
          )
          .onPressed,
      isNull,
    );

    await add(tester, 'Lavagem simples');
    await add(tester, 'Aromatizante');
    await add(tester, 'Aromatizante');
    await tester.tap(find.text('Desconto de R\$ 20,00'));
    await tester.pumpAndSettle();

    expect(find.text('140,00 pts'), findsOneWidget);

    await tester.tapButton('Enviar ao cliente');

    final (_, token, cart) = repository.requests.single;

    expect(token, mariaToken);
    expect(cart.discounts, [gasolineDiscount]);
    expect(cart.quantityOf(products[1]), 2);
    expect(sent, [('redemption-1', Decimal.fromInt(140))]);
  });

  test('stays busy while the request goes', () async {
    final cubit = RedemptionItemsCubit(
      getProducts: GetProducts(FakeCatalogRepository([], products)),
      requestRedemption: RequestRedemption(FakeRedemptionRepository()),
      operator: joao,
      customer: customer,
    )..changeQuantity(products.first, 1);
    final busy = <bool>[];
    final subscription = cubit.stream.listen((state) => busy.add(state.isBusy));

    await cubit.send();
    await pumpEventQueue();
    await subscription.cancel();
    await cubit.close();

    expect(busy, [true, false]);
  });

  testWidgets('takes a unit out with "−"', (tester) async {
    await pumpPage(tester);

    await add(tester, 'Lavagem simples');
    await tester.tap(find.bySemanticsLabel('Menos 1 Lavagem simples'));
    await tester.pumpAndSettle();

    expect(find.text('0,00 pts'), findsOneWidget);
  });

  testWidgets('tells that the customer left the screen', (tester) async {
    await pumpPage(tester, failure: const CustomerGone());

    await add(tester, 'Lavagem simples');
    await tester.tapButton('Enviar ao cliente');

    expect(find.text(RedemptionItemsCubit.customerGone), findsOneWidget);
    expect(sent, isEmpty);
  });

  testWidgets('tells when the server is not reachable', (tester) async {
    await pumpPage(tester, failure: Exception('offline'));

    await add(tester, 'Lavagem simples');
    await tester.tapButton('Enviar ao cliente');

    expect(find.text(RedemptionItemsCubit.sendFailed), findsOneWidget);
  });

  for (final (name, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets('in the $name theme, the page with items chosen meets the '
        'contrast and tap target guidelines', (tester) async {
      final semantics = tester.ensureSemantics();

      await pumpPage(tester, theme: theme);
      await add(tester, 'Lavagem simples');
      await tester.tap(find.text('Desconto de R\$ 20,00'));
      await tester.pumpAndSettle();

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    });
  }
}
