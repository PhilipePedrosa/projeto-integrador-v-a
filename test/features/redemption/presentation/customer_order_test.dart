import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/redemption/domain/nearby_customer.dart';
import 'package:conecta/features/redemption/domain/pair_with_customer.dart';
import 'package:conecta/features/redemption/domain/pairing_stage.dart';
import 'package:conecta/features/redemption/domain/redemption_errors.dart';
import 'package:conecta/features/redemption/domain/request_redemption.dart';
import 'package:conecta/features/redemption/presentation/customer_order_cubit.dart';
import 'package:conecta/features/redemption/presentation/customer_order_page.dart';
import 'package:conecta/features/redemption/presentation/pairing_label.dart';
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
  late List<String?> exits;

  CustomerOrderCubit cubit({Duration heartbeat = const Duration(seconds: 3)}) {
    return CustomerOrderCubit(
      requestRedemption: RequestRedemption(repository),
      pairWithCustomer: PairWithCustomer(repository),
      operator: joao,
      customer: customer,
      heartbeat: heartbeat,
    );
  }

  setUp(() {
    repository = FakeRedemptionRepository();
    sent = [];
    exits = [];
  });

  Future<void> pumpPage(
    WidgetTester tester, {
    Exception? failure,
    Exception? pairFailure,
    bool paired = true,
    CupertinoThemeData? theme,
  }) async {
    repository
      ..requestFailure = failure
      ..pairFailure = pairFailure;

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider(
          create: (_) => cubit()..start(),
          child: CustomerOrderPage(
            customer: customer,
            onSent: (id, total) => sent.add((id, total)),
            onExit: exits.add,
          ),
        ),
      ),
    );
    await tester.pump();
    if (paired) {
      repository.pairings.add(pairingWith(acknowledged: true));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 400));
  }

  PairingLabel label(WidgetTester tester) {
    return tester.widget<PairingLabel>(find.byType(PairingLabel));
  }

  CupertinoButton sendButton(WidgetTester tester) {
    return tester.widget<CupertinoButton>(
      find.widgetWithText(CupertinoButton, 'Enviar ao cliente'),
    );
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

  testWidgets('pairs with the customer and waits for the device of the '
      'customer before sending (T30, HU38 criterion 3)', (tester) async {
    await pumpPage(tester, paired: false);

    expect(repository.paired, [(null, mariaToken)]);
    expect(label(tester).stage, PairingStage.pairing);
    expect(label(tester).text, 'Conectando com Maria S.');
    expect(sendButton(tester).onPressed, isNull);
  });

  testWidgets('sends the order once the device of the customer confirms '
      '(T30, HU38 criterion 4, HU37 criterion 5)', (tester) async {
    await pumpPage(tester);

    expect(label(tester).stage, PairingStage.paired);
    expect(label(tester).text, 'Conectado com Maria S.');

    await tester.tapButton('Enviar ao cliente');

    expect(repository.requests, [(null, mariaToken)]);
    expect(sent, [('redemption-1', Decimal.fromInt(80))]);
    expect(repository.unpaired, isEmpty);
  });

  testWidgets('goes back to the list when another operator serves the '
      'customer (HU38 criterion 5)', (tester) async {
    await pumpPage(tester, pairFailure: const CustomerBusy(), paired: false);

    expect(exits, ['Outro operador já está atendendo Maria S.']);
  });

  testWidgets('goes back to the list when the customer leaves (HU38 '
      'criterion 6)', (tester) async {
    await pumpPage(tester);

    repository.pairings.add(null);
    await tester.pump();

    expect(exits, ['Maria S. saiu do resgate. Nada foi debitado.']);
  });

  testWidgets('goes back to the list when the customer is silent for more '
      'than 10 seconds (HU38 criterion 8)', (tester) async {
    await pumpPage(tester);

    repository.pairings.add(
      pairingWith(
        acknowledged: true,
        customerAhead: const Duration(seconds: -11),
      ),
    );
    await tester.pump();

    expect(exits, ['Maria S. saiu do resgate. Nada foi debitado.']);
    expect(repository.unpaired, [(null, mariaToken)]);
  });

  testWidgets('cancels from "Cancelar resgate", undoing the pairing (T30, '
      'HU38 criterion 7)', (tester) async {
    await pumpPage(tester);

    await tester.tapButton('Cancelar resgate');

    expect(repository.unpaired, [(null, mariaToken)]);
    expect(exits, [null]);
  });

  test('renews the pairing while the order is open and undoes it when the '
      'screen closes (HU38 criteria 7 and 8)', () async {
    final order = cubit(heartbeat: const Duration(milliseconds: 10));

    await order.start();
    await Future<void>.delayed(const Duration(milliseconds: 35));
    await order.close();
    final touches = repository.touchedPairings.length;
    await Future<void>.delayed(const Duration(milliseconds: 30));

    expect(touches, greaterThanOrEqualTo(2));
    expect(repository.touchedPairings, hasLength(touches));
    expect(repository.unpaired, [(null, mariaToken)]);
  });

  test('stays busy while the request goes', () async {
    final order = cubit();
    await order.start();
    repository.pairings.add(pairingWith(acknowledged: true));
    await pumpEventQueue();
    final busy = <bool>[];
    final subscription = order.stream.listen((state) => busy.add(state.isBusy));

    await order.send();
    await pumpEventQueue();
    await subscription.cancel();
    await order.close();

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
