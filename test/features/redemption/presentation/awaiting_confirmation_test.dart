import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/redemption/domain/redemption_outcome.dart';
import 'package:conecta/features/redemption/domain/redemption_status.dart';
import 'package:conecta/features/redemption/domain/request_redemption.dart';
import 'package:conecta/features/redemption/presentation/awaiting_confirmation_cubit.dart';
import 'package:conecta/features/redemption/presentation/awaiting_confirmation_page.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/redemption_fakes.dart';

void main() {
  late FakeRedemptionRepository repository;
  late List<RedemptionOutcome> finished;

  Future<void> pumpPage(
    WidgetTester tester, {
    CupertinoThemeData? theme,
  }) async {
    repository = FakeRedemptionRepository();
    finished = [];

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider(
          create: (_) => AwaitingConfirmationCubit(
            requestRedemption: RequestRedemption(repository),
            operator: joao.withAccessToken('token-of-joao'),
            redemptionId: 'redemption-1',
          )..start(),
          child: AwaitingConfirmationPage(
            customerName: 'Maria S.',
            total: Decimal.fromInt(80),
            onFinished: finished.add,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('waits for the customer to confirm in the own device (T31)', (
    tester,
  ) async {
    await pumpPage(tester);

    expect(find.text('Aguardando o cliente'), findsOneWidget);
    expect(
      find.text(
        'Maria S. precisa confirmar o resgate de 80,00 pontos.',
        findRichText: true,
      ),
      findsOneWidget,
    );
  });

  testWidgets('paints the name of the customer and the points in the green '
      'of the theme (T31)', (tester) async {
    await pumpPage(tester);

    final message = tester
        .widgetList<Text>(find.byType(Text))
        .firstWhere(
          (text) =>
              text.textSpan?.toPlainText() ==
              'Maria S. precisa confirmar o resgate de 80,00 pontos.',
        );
    final green = ConectaTheme.light().primaryColor.toARGB32();
    final highlighted = [
      for (final span
          in (message.textSpan! as TextSpan).children!.cast<TextSpan>())
        if (span.style?.color?.toARGB32() == green) span.text,
    ];

    expect(highlighted, ['Maria S.', '80,00 pontos']);
  });

  testWidgets('cancels the pending redemption and shows the outcome '
      '(HU31 criterion 3)', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text('Cancelar resgate'));
    await tester.pump();

    expect(repository.cancelled, [('token-of-joao', 'redemption-1')]);
    expect(
      tester
          .widget<CupertinoButton>(
            find.widgetWithText(CupertinoButton, 'Cancelar resgate'),
          )
          .onPressed,
      isNull,
    );

    repository.outcomes.add(
      const RedemptionOutcome(
        status: RedemptionStatus.cancelled,
        reason: 'cancelled',
      ),
    );
    await tester.pump();

    expect(finished.single.status, RedemptionStatus.cancelled);
  });

  testWidgets('keeps waiting while the redemption is pending', (tester) async {
    await pumpPage(tester);

    repository.outcomes.add(
      const RedemptionOutcome(status: RedemptionStatus.pending),
    );
    await tester.pump();

    expect(finished, isEmpty);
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
