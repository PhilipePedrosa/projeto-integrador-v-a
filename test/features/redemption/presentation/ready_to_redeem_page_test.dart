import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/redemption/domain/become_visible.dart';
import 'package:conecta/features/redemption/domain/redemption_errors.dart';
import 'package:conecta/features/redemption/presentation/ready_to_redeem_cubit.dart';
import 'package:conecta/features/redemption/presentation/ready_to_redeem_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/redemption_fakes.dart';

void main() {
  late FakePresenceBeacon beacon;
  late int closed;

  Future<void> pumpPage(
    WidgetTester tester, {
    Exception? beaconFailure,
    CupertinoThemeData? theme,
  }) async {
    beacon = FakePresenceBeacon(failure: beaconFailure);
    closed = 0;

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider(
          create: (_) => ReadyToRedeemCubit(
            becomeVisible: BecomeVisible(FakeRedemptionRepository(), beacon),
            order: sampleOrder,
          )..start(),
          child: ReadyToRedeemPage(order: sampleOrder, onClose: () => closed++),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('shows the waves while the device is visible (T21, HU29 '
      'criterion 1)', (tester) async {
    await pumpPage(tester);

    expect(find.text('Resgatar pontos'), findsOneWidget);
    expect(find.text('Aproxime-se do frentista'), findsOneWidget);
    expect(
      find.text('O seu aparelho está visível para o posto como Maria S.'),
      findsOneWidget,
    );
    expect(find.text('Saldo disponível'), findsOneWidget);
    expect(find.text('248,50 pts'), findsOneWidget);
    expect(
      find.text('Mantenha esta tela aberta até concluir o resgate.'),
      findsOneWidget,
    );
    expect(find.byKey(ReadyToRedeemPage.wavesKey), findsOneWidget);
  });

  testWidgets('shows the items of the order with the total (T21, HU37 '
      'criterion 4)', (tester) async {
    await pumpPage(tester);

    expect(find.text('Lavagem simples'), findsOneWidget);
    expect(find.text('Desconto de R\$ 20,00, gasolina comum'), findsOneWidget);
    expect(find.text('Total do pedido'), findsOneWidget);
    expect(find.text('80,00 pts'), findsNWidgets(2));
  });

  testWidgets('closes from "Fechar"', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text('Fechar'));

    expect(closed, 1);
  });

  testWidgets('asks to turn the Bluetooth on and tries again', (tester) async {
    await pumpPage(tester, beaconFailure: const BluetoothUnavailable());

    expect(find.text('Ligue o Bluetooth'), findsOneWidget);
    expect(find.byKey(ReadyToRedeemPage.wavesKey), findsNothing);

    beacon.failure = null;
    await tester.tap(find.text('Tentar de novo'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Aproxime-se do frentista'), findsOneWidget);
  });

  for (final (name, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets('in the $name theme, the page meets the contrast and tap '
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
