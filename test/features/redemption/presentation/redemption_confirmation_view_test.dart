import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/access/domain/biometric_kind.dart';
import 'package:conecta/features/redemption/domain/become_visible.dart';
import 'package:conecta/features/redemption/domain/confirm_redemption.dart';
import 'package:conecta/features/redemption/domain/confirmation_result.dart';
import 'package:conecta/features/redemption/domain/follow_pairing.dart';
import 'package:conecta/features/redemption/presentation/confirm_redemption_sheet.dart';
import 'package:conecta/features/redemption/presentation/ready_to_redeem_cubit.dart';
import 'package:conecta/features/redemption/presentation/redemption_confirmation_cubit.dart';
import 'package:conecta/features/redemption/presentation/redemption_confirmation_view.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';
import '../../../support/redemption_fakes.dart';

void main() {
  late FakeRedemptionRepository repository;
  late List<ConfirmationResult> results;

  Future<void> pumpView(
    WidgetTester tester, {
    BiometricKind? kind = BiometricKind.faceId,
    CupertinoThemeData? theme,
  }) async {
    repository = FakeRedemptionRepository();
    results = [];

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (_) => ReadyToRedeemCubit(
                becomeVisible: BecomeVisible(repository, FakePresenceBeacon()),
                followPairing: FollowPairing(repository),
                order: sampleOrder,
              )..start(),
            ),
            BlocProvider(
              create: (_) => RedemptionConfirmationCubit(
                confirmRedemption: ConfirmRedemption(
                  repository,
                  FakeBiometricAuthenticator(kind: kind),
                ),
              )..start(),
            ),
          ],
          child: RedemptionConfirmationView(
            biometricKind: kind,
            order: sampleOrder,
            onClose: () {},
            onFinished: results.add,
          ),
        ),
      ),
    );
    await tester.pump();
    repository.incoming.add('redemption-1');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('the sheet reaches the bottom edge, with square bottom corners '
      'and the buttons inside the safe area, so the rounded screen never '
      'cuts it (T22)', (tester) async {
    tester.view.padding = const FakeViewPadding(bottom: 102);
    addTearDown(tester.view.resetPadding);
    await pumpView(tester);

    final screen = tester.getRect(find.byType(RedemptionConfirmationView));
    final sheet = find.byType(ConfirmRedemptionSheet);
    final box = tester.widget<Container>(
      find.descendant(of: sheet, matching: find.byType(Container)).first,
    );
    final radius = (box.decoration! as BoxDecoration).borderRadius!.resolve(
      TextDirection.ltr,
    );

    expect(tester.getRect(sheet).bottom, screen.bottom);
    expect(radius.bottomLeft, Radius.zero);
    expect(radius.bottomRight, Radius.zero);
    expect(
      tester.getRect(find.text('Recusar')).bottom,
      lessThanOrEqualTo(screen.bottom - 34),
    );
  });

  testWidgets('asks to confirm the request of the operator (T22, RF27)', (
    tester,
  ) async {
    await pumpView(tester);

    expect(find.text('Confirmar resgate'), findsOneWidget);
    expect(find.text('João P. vai entregar os itens abaixo'), findsOneWidget);
    Finder inSheet(String text) => find.descendant(
      of: find.byType(ConfirmRedemptionSheet),
      matching: find.text(text),
    );

    expect(inSheet('Lavagem simples'), findsOneWidget);
    expect(inSheet('80,00 pts'), findsWidgets);
    expect(inSheet('Desconto de R\$ 20,00, gasolina comum'), findsOneWidget);
    expect(inSheet('Desconto'), findsOneWidget);
    expect(find.text('Total'), findsOneWidget);
    expect(find.text('Saldo após o resgate'), findsOneWidget);
    expect(find.text('168,50 pts'), findsOneWidget);
    expect(find.text('Confirmar com Face ID'), findsOneWidget);
    expect(find.text('Recusar'), findsOneWidget);
  });

  testWidgets('names the biometrics of Android', (tester) async {
    await pumpView(tester, kind: BiometricKind.deviceBiometrics);

    expect(find.text('Confirmar com a biometria'), findsOneWidget);
  });

  testWidgets('confirms with the code of the device when the device has no '
      'biometrics (HU37 criterion 7)', (tester) async {
    await pumpView(tester, kind: null);

    await tester.tap(find.text('Confirmar com o código do aparelho'));
    await tester.pump();

    expect(results, [Completed(sampleReceipt)]);
  });

  testWidgets('confirms and finishes with the receipt (HU32 criterion 1)', (
    tester,
  ) async {
    await pumpView(tester);

    await tester.tap(find.text('Confirmar com Face ID'));
    await tester.pump();

    expect(results, [Completed(sampleReceipt)]);
  });

  testWidgets('refuses and finishes (HU32 criterion 3)', (tester) async {
    await pumpView(tester);

    await tester.tap(find.text('Recusar'));
    await tester.pump();

    expect(results, [const NotCompleted('refused')]);
  });

  for (final (name, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets('in the $name theme, the request meets the contrast and tap '
        'target guidelines', (tester) async {
      final semantics = tester.ensureSemantics();

      await pumpView(tester, theme: theme);

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    });
  }
}
