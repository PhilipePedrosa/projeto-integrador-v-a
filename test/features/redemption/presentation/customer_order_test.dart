import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/redemption/domain/nearby_customer.dart';
import 'package:conecta/features/redemption/domain/redemption_errors.dart';
import 'package:conecta/features/redemption/domain/request_redemption.dart';
import 'package:conecta/features/redemption/presentation/customer_order_cubit.dart';
import 'package:conecta/features/redemption/presentation/customer_order_page.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/redemption_fakes.dart';
import '../../../support/sign_up_driver.dart';

void main() {
  final customer = NearbyCustomer(
    token: mariaToken,
    name: maria.name,
    items: maria.items,
    total: maria.total,
    signal: -60,
  );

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
          create: (_) => CustomerOrderCubit(
            requestRedemption: RequestRedemption(repository),
            operator: joao,
            customer: customer,
          ),
          child: CustomerOrderPage(
            customer: customer,
            onSent: (id, total) => sent.add((id, total)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows the items and the total that the customer chose, with '
      'the same layout as the confirmation (T30, HU37 criterion 5)', (
    tester,
  ) async {
    await pumpPage(tester);

    expect(find.text('Pedido de Maria S.'), findsOneWidget);
    expect(
      find.text('Confira os itens com o cliente e envie para a confirmação'),
      findsOneWidget,
    );
    expect(find.text('Lavagem simples'), findsOneWidget);
    expect(find.text('Desconto de R\$ 20,00, gasolina comum'), findsOneWidget);
    expect(find.text('Total'), findsOneWidget);
    expect(find.text('80,00 pts'), findsNWidgets(2));
  });

  testWidgets('lets the operator change nothing and never shows the balance '
      'of the customer (HU37 criterion 5, RN38)', (tester) async {
    await pumpPage(tester);

    expect(find.bySemanticsLabel(RegExp('Mais 1')), findsNothing);
    expect(find.bySemanticsLabel(RegExp('Menos 1')), findsNothing);
    expect(find.textContaining('Saldo'), findsNothing);
    expect(find.textContaining('saldo'), findsNothing);
  });

  testWidgets('sends the order to the customer (HU37 criterion 5)', (
    tester,
  ) async {
    await pumpPage(tester);

    await tester.tapButton('Enviar ao cliente');

    expect(repository.requests, [(null, mariaToken)]);
    expect(sent, [('redemption-1', Decimal.fromInt(80))]);
  });

  test('stays busy while the request goes', () async {
    final cubit = CustomerOrderCubit(
      requestRedemption: RequestRedemption(FakeRedemptionRepository()),
      operator: joao,
      customer: customer,
    );
    final busy = <bool>[];
    final subscription = cubit.stream.listen((state) => busy.add(state.isBusy));

    await cubit.send();
    await pumpEventQueue();
    await subscription.cancel();
    await cubit.close();

    expect(busy, [true, false]);
  });

  testWidgets('tells that the customer left the screen', (tester) async {
    await pumpPage(tester, failure: const CustomerGone());

    await tester.tapButton('Enviar ao cliente');

    expect(find.text(CustomerOrderCubit.customerGone), findsOneWidget);
    expect(sent, isEmpty);
  });

  testWidgets('tells when the server is not reachable', (tester) async {
    await pumpPage(tester, failure: Exception('offline'));

    await tester.tapButton('Enviar ao cliente');

    expect(find.text(CustomerOrderCubit.sendFailed), findsOneWidget);
  });

  for (final (name, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets('in the $name theme, the order meets the contrast and tap '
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
