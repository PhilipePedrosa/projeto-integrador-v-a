import 'dart:async';

import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/redemption/domain/counter_customer.dart';
import 'package:conecta/features/redemption/domain/find_nearby_customers.dart';
import 'package:conecta/features/redemption/domain/nearby_customer.dart';
import 'package:conecta/features/redemption/domain/pairing_stage.dart';
import 'package:conecta/features/redemption/domain/redemption_errors.dart';
import 'package:conecta/features/redemption/presentation/nearby_customers_cubit.dart';
import 'package:conecta/features/redemption/presentation/nearby_customers_page.dart';
import 'package:conecta/features/redemption/presentation/pairing_label.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/redemption_fakes.dart';

void main() {
  late FakePresenceScanner scanner;
  late FakeRedemptionRepository repository;
  late List<NearbyCustomer> chosen;
  late int cancelled;
  late DateTime clock;

  Future<void> pumpPage(
    WidgetTester tester, {
    Map<String, CounterCustomer>? present,
    CupertinoThemeData? theme,
  }) async {
    scanner = FakePresenceScanner();
    repository = FakeRedemptionRepository(present: present);
    chosen = [];
    cancelled = 0;
    clock = DateTime(2026, 11, 25, 14);

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider(
          create: (_) => NearbyCustomersCubit(
            findNearbyCustomers: FindNearbyCustomers(scanner, repository),
            now: () => clock,
          )..start(),
          child: NearbyCustomersPage(
            operatorName: 'João Pereira',
            onChosen: chosen.add,
            onCancel: () => cancelled++,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> showList(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> wait(WidgetTester tester, int seconds) async {
    for (var second = 0; second < seconds; second++) {
      clock = clock.add(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
    }
  }

  testWidgets('shows the operator, the search and the instructions (T29)', (
    tester,
  ) async {
    await pumpPage(tester);

    expect(find.text('Clientes próximos'), findsOneWidget);
    expect(find.text('Operador: João Pereira'), findsOneWidget);
    expect(find.text('Procurando aparelhos'), findsOneWidget);
    expect(
      find.text(
        'Peça ao cliente para abrir o Conecta e tocar em Resgatar pontos.',
      ),
      findsOneWidget,
    );
    expect(
      find.text('Mantenha esta tela aberta durante a busca.'),
      findsOneWidget,
    );
    expect(scanner.isScanning, isTrue);
  });

  testWidgets('moves the dots of the search every 0.6 second', (tester) async {
    await pumpPage(tester);

    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Procurando aparelhos.'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Procurando aparelhos..'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Procurando aparelhos...'), findsOneWidget);
  });

  testWidgets('lists the customer in the screen of the redemption by the '
      'abbreviated name (HU30 criterion 1)', (tester) async {
    await pumpPage(tester);

    scanner.see(mariaToken, -60);
    await showList(tester);

    expect(find.text('Maria S.'), findsOneWidget);
    expect(find.text('MS'), findsOneWidget);
    expect(repository.identified, [mariaToken]);
  });

  testWidgets('asks the server once for a customer seen many times', (
    tester,
  ) async {
    await pumpPage(tester);
    final gate = repository.identifyGate = Completer();

    scanner.see(mariaToken, -60);
    await tester.pump();
    scanner
      ..see(mariaToken, -62)
      ..see(mariaToken, -61);
    await tester.pump();
    gate.complete();
    await showList(tester);

    expect(repository.identified, [mariaToken]);
  });

  testWidgets('puts the strongest signal first (HU30 criterion 2)', (
    tester,
  ) async {
    await pumpPage(tester);

    scanner
      ..see(mariaToken, -75)
      ..see(ricardoToken, -55);
    await showList(tester);

    expect(
      tester.getTopLeft(find.text('Ricardo A.')).dy,
      lessThan(tester.getTopLeft(find.text('Maria S.')).dy),
    );
  });

  testWidgets('shows a company by the name the server gives (HU30 '
      'criterion 3)', (tester) async {
    await pumpPage(
      tester,
      present: {
        mariaToken: CounterCustomer(
          name: 'Cerrado Log',
          items: maria.items,
          total: maria.total,
        ),
      },
    );

    scanner.see(mariaToken, -60);
    await showList(tester);

    expect(find.text('Cerrado Log'), findsOneWidget);
  });

  testWidgets('takes out the customer whose signal is gone, with a smooth '
      'transition (HU30 criterion 4)', (tester) async {
    await pumpPage(tester);

    scanner.see(mariaToken, -60);
    await showList(tester);
    await wait(tester, 5);

    expect(find.text('Maria S.'), findsOneWidget);

    clock = clock.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 100));

    final fading = tester.widget<FadeTransition>(
      find
          .ancestor(
            of: find.text('Maria S.'),
            matching: find.byType(FadeTransition),
          )
          .first,
    );

    expect(fading.opacity.value, lessThan(1));

    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Maria S.'), findsNothing);
  });

  testWidgets('chooses the customer touched', (tester) async {
    await pumpPage(tester);

    scanner.see(mariaToken, -60);
    await showList(tester);
    await tester.tap(find.text('Maria S.'));

    expect(chosen.single.token, mariaToken);
  });

  testWidgets('stops the search when the screen closes', (tester) async {
    await pumpPage(tester);

    await tester.pumpWidget(const SizedBox());

    expect(scanner.isScanning, isFalse);
  });

  testWidgets('asks to turn the Bluetooth on', (tester) async {
    await pumpPage(tester);

    scanner.fail(const BluetoothUnavailable());
    await showList(tester);

    expect(
      find.text('Ligue o Bluetooth para procurar os clientes.'),
      findsOneWidget,
    );
  });

  testWidgets('leaves from "Cancelar"', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text('Cancelar'));

    expect(cancelled, 1);
  });

  for (final (name, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets('in the $name theme, the page meets the contrast and tap '
        'target guidelines', (tester) async {
      final semantics = tester.ensureSemantics();

      await pumpPage(tester, theme: theme);
      scanner.see(mariaToken, -60);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    });
  }

  testWidgets('shows the search for the customers in the label (T29, HU38 '
      'criterion 2)', (tester) async {
    await pumpPage(tester);

    final label = tester.widget<PairingLabel>(find.byType(PairingLabel));
    expect(label.stage, PairingStage.searching);
    expect(label.text, 'Procurando clientes');
  });

  testWidgets('tells why the operator came back to the list (T29, HU38 '
      'criterion 6)', (tester) async {
    await pumpPage(tester);

    tester
        .element(find.byType(NearbyCustomersPage))
        .read<NearbyCustomersCubit>()
        .notify('Maria S. saiu do resgate. Nada foi debitado.');
    await tester.pump();
    await tester.pump();

    expect(
      find.text('Maria S. saiu do resgate. Nada foi debitado.'),
      findsOneWidget,
    );

    await tester.pump(const Duration(seconds: 1));

    expect(
      find.text('Maria S. saiu do resgate. Nada foi debitado.'),
      findsOneWidget,
    );
  });
}
