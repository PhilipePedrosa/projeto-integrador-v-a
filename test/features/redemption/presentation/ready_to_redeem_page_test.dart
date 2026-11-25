import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/redemption/domain/become_visible.dart';
import 'package:conecta/features/redemption/domain/follow_pairing.dart';
import 'package:conecta/features/redemption/domain/pairing_stage.dart';
import 'package:conecta/features/redemption/domain/redemption_errors.dart';
import 'package:conecta/features/redemption/presentation/pairing_label.dart';
import 'package:conecta/features/redemption/presentation/ready_to_redeem_cubit.dart';
import 'package:conecta/features/redemption/presentation/ready_to_redeem_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/redemption_fakes.dart';

void main() {
  late FakePresenceBeacon beacon;
  late FakeRedemptionRepository repository;
  late int closed;

  Future<void> pumpPage(
    WidgetTester tester, {
    Exception? beaconFailure,
    CupertinoThemeData? theme,
  }) async {
    beacon = FakePresenceBeacon(failure: beaconFailure);
    repository = FakeRedemptionRepository();
    closed = 0;

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider(
          create: (_) => ReadyToRedeemCubit(
            becomeVisible: BecomeVisible(repository, beacon),
            followPairing: FollowPairing(repository),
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

  testWidgets('cancels the redemption from "Cancelar resgate", in place of '
      '"Fechar" (T21, HU39 criterion 3)', (tester) async {
    await pumpPage(tester);

    expect(find.text('Fechar'), findsNothing);
    await tester.ensureVisible(find.text('Cancelar resgate'));
    await tester.tap(find.text('Cancelar resgate'));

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

  PairingLabel label(WidgetTester tester) {
    return tester.widget<PairingLabel>(find.byType(PairingLabel));
  }

  testWidgets('shows the search for the operator in the label (T21, HU38 '
      'criterion 1)', (tester) async {
    await pumpPage(tester);

    expect(label(tester).stage, PairingStage.searching);
    expect(label(tester).text, 'Procurando o frentista');
  });

  testWidgets('shows the operator who checks the order once paired (T21, '
      'HU38 criterion 4)', (tester) async {
    await pumpPage(tester);

    repository.pairings.add(pairingWith(acknowledged: true));
    await tester.pump();

    expect(label(tester).stage, PairingStage.paired);
    expect(label(tester).text, 'Conectado com João P.');
    expect(find.text('João P. está conferindo o seu pedido'), findsOneWidget);
    expect(find.text('Aproxime-se do frentista'), findsNothing);
  });

  testWidgets('tells that the operator left and searches again (T21, HU38 '
      'criterion 7)', (tester) async {
    await pumpPage(tester);

    repository.pairings.add(pairingWith(acknowledged: true));
    await tester.pump();
    repository.pairings.add(pairingWith(operatorId: null));
    await tester.pump();

    expect(label(tester).stage, PairingStage.searching);
    expect(
      find.text('João P. saiu do resgate. Nada foi debitado.'),
      findsOneWidget,
    );
    expect(find.text('Aproxime-se do frentista'), findsOneWidget);
  });
}
