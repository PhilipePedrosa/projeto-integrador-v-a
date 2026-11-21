import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/wallet/presentation/wallet_cubit.dart';
import 'package:conecta/features/wallet/presentation/wallet_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/wallet_fakes.dart';

void main() {
  final now = DateTime(2026, 11, 10, 22);
  var redemptions = 0;

  Future<WalletCubit> pumpPage(
    WidgetTester tester,
    FakeWalletRepository repository, {
    CupertinoThemeData? theme,
  }) async {
    final cubit = WalletCubit(walletRepository: repository, now: () => now);

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider.value(
          value: cubit,
          child: WalletPage(now: () => now, onRedeem: () => redemptions++),
        ),
      ),
    );
    await cubit.load();
    await tester.pumpAndSettle();

    return cubit;
  }

  testWidgets('shows the points, the liters and the available discounts '
      '(criterion 1, T13)', (tester) async {
    await pumpPage(tester, FakeWalletRepository(stored: sampleWallet));

    expect(find.text('Saldo'), findsWidgets);
    expect(find.text('Pontos disponíveis'), findsOneWidget);
    expect(find.text('248,50'), findsOneWidget);
    expect(find.text('Litragem acumulada'), findsOneWidget);
    expect(find.text('291,00 L'), findsOneWidget);
    expect(find.text('Descontos disponíveis'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('starts the redemption from "Resgatar pontos" (T13, HU29)', (
    tester,
  ) async {
    redemptions = 0;
    await pumpPage(tester, FakeWalletRepository(stored: sampleWallet));

    await tester.tap(find.text('Resgatar pontos'));

    expect(redemptions, 1);
  });

  testWidgets('groups the history by date, with the hour and two decimal '
      'places (criterion 2, RN61 to RN63)', (tester) async {
    await pumpPage(tester, FakeWalletRepository(stored: sampleWallet));

    for (final text in [
      '12/10',
      '9h',
      'Desconto conquistado',
      'R\$ 20 aos 200 L de gasolina comum',
      '+1',
      '08/10',
      '7h58',
      'Resgate de pontos',
      'Lavagem simples',
      '−80,00',
      '06/10',
      '12h20',
      'Abastecimento',
      '+38,20',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }

    await tester.scrollUntilVisible(find.text('28/12/2025'), 100);

    expect(find.text('Desconto expirado'), findsOneWidget);
    expect(find.text('−1'), findsOneWidget);
  });

  testWidgets('tells when there is no transaction yet', (tester) async {
    await pumpPage(
      tester,
      FakeWalletRepository(stored: sampleWallet, history: const []),
    );

    expect(find.text('Nenhuma transação ainda.'), findsOneWidget);
  });

  testWidgets('shows the stored data and the date of the last '
      'synchronization when offline (criterion 3)', (tester) async {
    await pumpPage(
      tester,
      FakeWalletRepository(
        stored: sampleWallet,
        offline: true,
        lastSynchronization: DateTime(2026, 11, 9, 21, 5),
      ),
    );

    expect(
      find.text('Sem conexão. Dados de 09/11/2026 às 21h05.'),
      findsOneWidget,
    );
    expect(find.text('248,50'), findsOneWidget);
  });

  testWidgets('tells when the device has never synchronized the wallet', (
    tester,
  ) async {
    await pumpPage(tester, FakeWalletRepository(offline: true));

    expect(
      find.text(
        'Sem conexão. O saldo aparece depois da primeira '
        'sincronização.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('loads the next page when the customer reaches the end '
      '(RNF20)', (tester) async {
    final repository = FakeWalletRepository(
      stored: sampleWallet,
      history: [
        for (var index = 0; index < 55; index++)
          sampleTransaction(DateTime(2026, 9, 1).add(Duration(hours: index))),
      ],
    );

    await pumpPage(tester, repository);
    await tester.fling(
      find.byType(CustomScrollView),
      const Offset(0, -20000),
      5000,
    );
    await tester.pumpAndSettle();

    expect(repository.requestedPages, contains(1));
  });

  testWidgets('shows each refueling with the fuel, the date, the hour, the '
      'liters, the price and the points, grouped by month (HU14 criterion 1, '
      'T14)', (tester) async {
    await pumpPage(tester, FakeWalletRepository(stored: sampleWallet));

    await tester.tap(find.text('Abastecimentos'));
    await tester.pumpAndSettle();

    expect(find.text('Gasolina comum'), findsWidgets);

    for (final text in [
      'Outubro',
      '06/10',
      '12h20',
      '38,20 L a R\$ 6,29',
      '+38,20',
      'Etanol',
      '03/10',
      '18h45',
      '35,50 L a R\$ 4,39',
      '+28,40',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }

    await tester.scrollUntilVisible(find.text('Dezembro de 2025'), 100);

    expect(find.text('28/12/2025'), findsOneWidget);
  });

  testWidgets('tells when there is no refueling yet', (tester) async {
    await pumpPage(
      tester,
      FakeWalletRepository(stored: sampleWallet, refuelings: const []),
    );

    await tester.tap(find.text('Abastecimentos'));
    await tester.pumpAndSettle();

    expect(find.text('Nenhum abastecimento contabilizado ainda.'), findsOne);
  });

  testWidgets('loads the next page of refuelings when the customer reaches '
      'the end (HU14 criterion 2)', (tester) async {
    final repository = FakeWalletRepository(
      stored: sampleWallet,
      refuelings: [
        for (var index = 0; index < 55; index++)
          sampleRefueling(DateTime(2026, 9, 1).add(Duration(hours: index))),
      ],
    );

    await pumpPage(tester, repository);
    await tester.tap(find.text('Abastecimentos'));
    await tester.pumpAndSettle();
    await tester.fling(
      find.byType(CustomScrollView),
      const Offset(0, -20000),
      5000,
    );
    await tester.pumpAndSettle();

    expect(repository.requestedRefuelingPages, contains(1));
  });

  for (final (name, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets('in the $name theme, the balance meets the contrast and tap '
        'target guidelines', (tester) async {
      final semantics = tester.ensureSemantics();

      await pumpPage(
        tester,
        FakeWalletRepository(
          stored: sampleWallet,
          offline: true,
          lastSynchronization: DateTime(2026, 11, 9, 21, 5),
        ),
        theme: theme,
      );

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

      await tester.tap(find.text('Abastecimentos'));
      await tester.pumpAndSettle();

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });
  }
}
